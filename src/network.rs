use crate::block::Block;
use crate::miner::MicroBlock;
use crate::transaction::Transaction;
use rand::seq::SliceRandom;
use serde::{Deserialize, Serialize};
use std::collections::HashSet;
use std::io::{BufRead, BufReader, Write};
use std::net::{TcpListener, TcpStream};
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::Duration;

pub const VERSION_SIGNALING_EPOCHS: u64 = 672; // 7 Tage à 96 Epochen

#[derive(Debug, Clone, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub enum NodeRole {
    Smartphone,
    DesktopArchive,
    BootstrapRelay,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PeerInfo {
    pub peer_id: String,
    pub multiaddr: String, // z. B. "127.0.0.1:9000"
    pub role: NodeRole,
    pub protocol_version: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RoutingPhase {
    Stem,  // Dandelion++ Stängel-Phase (1 zufälliger Hop zur IP-Verschleierung)
    Fluff, // Breite Gossip-Verteilung im gesamten Netz
}

#[derive(Debug, Clone)]
pub struct RoutedMessage {
    pub tx: Transaction,
    pub phase: RoutingPhase,
    pub target_peers: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LazyClaimProof {
    pub wallet_address: String,
    pub pubkey_hex: String,
    pub epoch: u64,
    pub offline_epochs: u64,
    pub vrf_hash: String,
    pub reward_micro: u64,
    pub signature: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub enum P2pWireMessage {
    Hello {
        peer: PeerInfo,
        current_epoch: u64,
    },
    NewBlock {
        block: Block,
    },
    NewTransaction {
        tx: Transaction,
        is_fluff: bool,
    },
    LazyClaim {
        claim: LazyClaimProof,
    },
    MinedMicroBlock {
        block: MicroBlock,
    },
    PunchRequest {
        requester_id: String,
        target_peer_id: String,
        public_addr: String,
    },
    PunchOffer {
        peer_id: String,
        peer_addr: String,
    },
}

pub struct P2pNetwork {
    pub local_peer_id: String,
    pub listen_addr: String,
    pub local_role: NodeRole,
    pub bootstrap_peers: Vec<PeerInfo>,
    pub active_peers: Vec<PeerInfo>,
    seen_tx_signatures: HashSet<String>,
}

impl P2pNetwork {
    pub fn new(local_peer_id: &str, local_role: NodeRole) -> Self {
        Self::with_port(local_peer_id, 9000, local_role)
    }

    pub fn with_port(local_peer_id: &str, port: u16, local_role: NodeRole) -> Self {
        let bootstrap_peers = vec![PeerInfo {
            peer_id: "AFK_Bootstrap_Seed_1".into(),
            multiaddr: "127.0.0.1:9000".into(),
            role: NodeRole::BootstrapRelay,
            protocol_version: 1,
        }];

        Self {
            local_peer_id: local_peer_id.to_string(),
            listen_addr: format!("127.0.0.1:{}", port),
            local_role,
            bootstrap_peers,
            active_peers: Vec::new(),
            seen_tx_signatures: HashSet::new(),
        }
    }

    pub fn add_discovered_peer(&mut self, peer: PeerInfo) {
        if peer.peer_id != self.local_peer_id
            && peer.multiaddr != self.listen_addr
            && !self.active_peers.iter().any(|p| p.multiaddr == peer.multiaddr)
        {
            self.active_peers.push(peer);
        }
    }

    /// Akku- & Roaming-Schutz (Kapitel 12.11)
    pub fn can_sync_network(battery_percent: u8, is_charging: bool, is_roaming: bool) -> bool {
        if is_roaming {
            return false;
        }
        battery_percent >= 15 || is_charging
    }

    fn network_cipher_key() -> [u8; 32] {
        use sha2::{Digest, Sha256};
        let mut h = Sha256::new();
        h.update(b"AFK_TIMECOIN_P2P_TRANSPORT_KEY_V1");
        if let Ok(psk) = std::env::var("AFK_NETWORK_PSK") {
            h.update(psk.as_bytes());
        }
        h.finalize().into()
    }

    fn encrypt_wire_payload(plaintext_json: &str) -> Option<String> {
        use aes_gcm::{aead::{Aead, KeyInit}, Aes256Gcm, Nonce};
        use base64::{engine::general_purpose::STANDARD as B64, Engine as _};
        use rand::RngCore;

        let key = Self::network_cipher_key();
        let cipher = Aes256Gcm::new_from_slice(&key).ok()?;
        let mut nonce_bytes = [0u8; 12];
        rand::rngs::OsRng.fill_bytes(&mut nonce_bytes);
        let ciphertext = cipher
            .encrypt(Nonce::from_slice(&nonce_bytes), plaintext_json.as_bytes())
            .ok()?;

        Some(format!(
            "AFK_ENC_V1:{}:{}",
            B64.encode(nonce_bytes),
            B64.encode(ciphertext)
        ))
    }

    fn decrypt_wire_payload(raw_line: &str) -> Option<String> {
        let trimmed = raw_line.trim();
        if let Some(rest) = trimmed.strip_prefix("AFK_ENC_V1:") {
            use aes_gcm::{aead::{Aead, KeyInit}, Aes256Gcm, Nonce};
            use base64::{engine::general_purpose::STANDARD as B64, Engine as _};

            let (nonce_b64, cipher_b64) = rest.split_once(':')?;
            let nonce_bytes = B64.decode(nonce_b64).ok()?;
            let cipher_bytes = B64.decode(cipher_b64).ok()?;
            if nonce_bytes.len() != 12 {
                return None;
            }
            let key = Self::network_cipher_key();
            let cipher = Aes256Gcm::new_from_slice(&key).ok()?;
            let plaintext = cipher
                .decrypt(Nonce::from_slice(&nonce_bytes), cipher_bytes.as_ref())
                .ok()?;
            String::from_utf8(plaintext).ok()
        } else {
            // Abwärtskompatibilität für unverschlüsselte v0.2.0-Peers
            Some(trimmed.to_string())
        }
    }

    /// Startet einen DoS-gehärteten, verschlüsselten Hintergrund-TCP-Listener
    pub fn start_listener(
        listen_addr: String,
        inbox: Arc<Mutex<Vec<P2pWireMessage>>>,
    ) -> Result<(), String> {
        let listener = TcpListener::bind(&listen_addr)
            .map_err(|e| format!("Port {} belegt ({})", listen_addr, e))?;

        thread::spawn(move || {
            for stream in listener.incoming().flatten() {
                let inbox_clone = Arc::clone(&inbox);
                thread::spawn(move || {
                    use std::io::Read;
                    let _ = stream.set_read_timeout(Some(Duration::from_secs(5)));
                    // Max. 64 KB pro Nachricht gegen Speicher-DoS
                    let limited = stream.take(65_536);
                    let mut reader = BufReader::new(limited);
                    let mut line = String::new();
                    if reader.read_line(&mut line).is_ok() {
                        if let Some(json_str) = Self::decrypt_wire_payload(&line) {
                            if let Ok(msg) = serde_json::from_str::<P2pWireMessage>(&json_str) {
                                if let Ok(mut queue) = inbox_clone.lock() {
                                    queue.push(msg);
                                }
                            }
                        }
                    }
                });
            }
        });

        Ok(())
    }

    /// Sendet eine AES-256-GCM-verschlüsselte Nachricht direkt an einen Peer
    pub fn send_to_addr(addr: &str, msg: &P2pWireMessage) -> bool {
        if let Ok(mut stream) = TcpStream::connect_timeout(
            &addr.parse().unwrap_or_else(|_| "127.0.0.1:9000".parse().unwrap()),
            Duration::from_millis(600),
        ) {
            let _ = stream.set_write_timeout(Some(Duration::from_secs(3)));
            if let Ok(json) = serde_json::to_string(msg) {
                if let Some(encrypted) = Self::encrypt_wire_payload(&json) {
                    return writeln!(stream, "{}", encrypted).is_ok();
                }
            }
        }
        false
    }

    /// Verteilt einen neuen Block an alle verbundenen Peers
    pub fn broadcast_block(&self, block: &Block) -> usize {
        let msg = P2pWireMessage::NewBlock {
            block: block.clone(),
        };
        let mut sent = 0;
        for peer in &self.active_peers {
            if Self::send_to_addr(&peer.multiaddr, &msg) {
                sent += 1;
            }
        }
        sent
    }

    /// Dandelion++ Routing + echter Versand über TCP
    pub fn route_transaction(
        &mut self,
        tx: Transaction,
        is_originator: bool,
        stem_hops_remaining: u8,
    ) -> Option<RoutedMessage> {
        if !self.seen_tx_signatures.insert(tx.signature.clone()) {
            return None;
        }

        let candidates: Vec<PeerInfo> = self.active_peers.clone();
        if candidates.is_empty() {
            return None;
        }

        if is_originator || stem_hops_remaining > 0 {
            let mut rng = rand::thread_rng();
            let next_hop = candidates.choose(&mut rng).unwrap().clone();
            let wire = P2pWireMessage::NewTransaction {
                tx: tx.clone(),
                is_fluff: false,
            };
            let _ = Self::send_to_addr(&next_hop.multiaddr, &wire);
            Some(RoutedMessage {
                tx,
                phase: RoutingPhase::Stem,
                target_peers: vec![next_hop.multiaddr],
            })
        } else {
            let wire = P2pWireMessage::NewTransaction {
                tx: tx.clone(),
                is_fluff: true,
            };
            let mut targets = Vec::new();
            for p in &candidates {
                if Self::send_to_addr(&p.multiaddr, &wire) {
                    targets.push(p.multiaddr.clone());
                }
            }
            Some(RoutedMessage {
                tx,
                phase: RoutingPhase::Fluff,
                target_peers: targets,
            })
        }
    }

    /// On-Chain Version Signaling (Kapitel 12.9)
    pub fn check_version_upgrade(&self, target_version: u32) -> bool {
        if self.active_peers.is_empty() {
            return false;
        }
        let supporting = self
            .active_peers
            .iter()
            .filter(|p| p.protocol_version >= target_version)
            .count();
        (supporting * 100) / self.active_peers.len() >= 75
    }
}

pub const DEFAULT_DNS_SEEDS: &[&str] = &[
    "seed1.afk-chain.org:9000",
    "seed2.afk-chain.org:9000",
];

impl P2pNetwork {
    pub fn resolve_dns_seeds() -> Vec<String> {
        let mut discovered = Vec::new();
        let mut seed_hosts: Vec<String> = DEFAULT_DNS_SEEDS.iter().map(|s| s.to_string()).collect();

        if let Ok(extra) = std::fs::read_to_string("seeds.txt") {
            for line in extra.lines() {
                let trimmed = line.trim();
                if !trimmed.is_empty() && !trimmed.starts_with('#') {
                    seed_hosts.push(trimmed.to_string());
                }
            }
        }

        for host in seed_hosts {
            if let Ok(addrs) = std::net::ToSocketAddrs::to_socket_addrs(&host) {
                for addr in addrs {
                    let ip_port = addr.to_string();
                    if !discovered.contains(&ip_port) {
                        discovered.push(ip_port);
                    }
                }
            }
        }

        if discovered.is_empty() {
            discovered.push("127.0.0.1:9000".to_string());
        }
        discovered
    }
}
