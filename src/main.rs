#![allow(dead_code)]

mod achievements;
mod block;
mod consensus;
mod miner;
mod network;
mod rewards;
mod storage;
mod transaction;
mod wallet;

use achievements::evaluate_achievements;
use block::Block;
use consensus::{check_vrf_win, streak_multiplier_num, WinnerProof};
use network::{NodeRole, P2pNetwork, P2pWireMessage, PeerInfo};
use rewards::{calculate_non_winner_share, get_epoch_pools, MICRO_UNIT, TOTAL_MINTING_EPOCHS};
use serde::{Deserialize, Serialize};
use std::env;
use std::fs;
use std::io::{self, Write};
use std::sync::{Arc, Mutex};
use std::time::{SystemTime, UNIX_EPOCH};
use storage::ChainStorage;
use transaction::Transaction;
use wallet::{AfkWallet, LockDurationMonths};

#[derive(Debug, Clone, Serialize, Deserialize)]
struct NodeState {
    wallet: AfkWallet,
    current_epoch: u64,
    last_block_hash: String,
    nonce: u64,
    qualified_days_this_month: u8,
}

impl NodeState {
    fn load_or_init(wallet_file: &str) -> Self {
        if let Ok(data) = fs::read_to_string(wallet_file) {
            if let Ok(state) = serde_json::from_str::<NodeState>(&data) {
                return state;
            }
        }
        let mut wallet = AfkWallet::generate();
        wallet.liquid_balance_micro = 100 * MICRO_UNIT;
        let state = Self {
            wallet,
            current_epoch: 0,
            last_block_hash: "0000000000000000000000000000000000000000000000000000000000000000".into(),
            nonce: 0,
            qualified_days_this_month: 20,
        };
        state.save(wallet_file);
        state
    }

    fn save(&self, wallet_file: &str) {
        if let Ok(json) = serde_json::to_string_pretty(self) {
            let _ = fs::write(wallet_file, json);
        }
    }
}

fn format_time(micro: u64) -> String {
    format!("{}.{:08} TIME", micro / MICRO_UNIT, micro % MICRO_UNIT)
}

fn read_input(prompt: &str) -> String {
    print!("{}", prompt);
    let _ = io::stdout().flush();
    let mut input = String::new();
    let _ = io::stdin().read_line(&mut input);
    input.trim().to_string()
}

fn process_inbox(
    inbox: &Arc<Mutex<Vec<P2pWireMessage>>>,
    net: &mut P2pNetwork,
    state: &mut NodeState,
    store: &mut ChainStorage,
    wallet_file: &str,
) -> usize {
    let messages: Vec<P2pWireMessage> = {
        if let Ok(mut queue) = inbox.lock() {
            queue.drain(..).collect()
        } else {
            Vec::new()
        }
    };

    let count = messages.len();
    for msg in messages {
        match msg {
            P2pWireMessage::Hello { peer, current_epoch } => {
                println!(
                    "\n[P2P] Neuer Peer verbunden: {} ({}) auf Epoche #{}",
                    peer.peer_id, peer.multiaddr, current_epoch
                );
                let reply = P2pWireMessage::Hello {
                    peer: PeerInfo {
                        peer_id: net.local_peer_id.clone(),
                        multiaddr: net.listen_addr.clone(),
                        role: net.local_role.clone(),
                        protocol_version: 1,
                    },
                    current_epoch: state.current_epoch,
                };
                let _ = P2pNetwork::send_to_addr(&peer.multiaddr, &reply);
                net.add_discovered_peer(peer);
            }
            P2pWireMessage::NewBlock { block } => {
                if block.epoch > state.current_epoch && block.validate().is_ok() {
                    println!(
                        "\n[P2P SYNC] Block #{} von Peer empfangen & validiert (Hash: {}...)",
                        block.epoch,
                        &block.hash[..12]
                    );
                    state.current_epoch = block.epoch;
                    state.last_block_hash = block.hash.clone();
                    let _ = store.push_block(block, 90, true);
                    state.save(wallet_file);
                }
            }
            P2pWireMessage::NewTransaction { tx, is_fluff } => {
                let fees = tx.calculate_split(state.current_epoch, TOTAL_MINTING_EPOCHS);
                if tx.receiver == state.wallet.public_address {
                    state.wallet.liquid_balance_micro += fees.receiver_amount;
                    state.save(wallet_file);
                    println!(
                        "\n[P2P ZAHLUNGSEINGANG] +{} erhalten von {}...!",
                        format_time(fees.receiver_amount),
                        &tx.sender[..12]
                    );
                } else {
                    println!(
                        "\n[P2P GOSSIP] Transaktion über {} (Fluff: {}) weitergeleitet.",
                        format_time(tx.amount_micro),
                        is_fluff
                    );
                    let _ = net.route_transaction(tx, false, 0);
                }
            }
            P2pWireMessage::LazyClaim { claim } => {
                println!("[LazyClaim] Epoche {} | Wallet {} | Reward: {} Micro-TIME", claim.epoch, claim.wallet_address, claim.reward_micro);
            }
            P2pWireMessage::PunchRequest { requester_id, public_addr, .. } => {
                println!("[NAT-Punch] Hole-Punching-Anfrage von {} ({})", requester_id, public_addr);
            }
            P2pWireMessage::PunchOffer { peer_id, peer_addr } => {
                println!("[NAT-Punch] Peer-Angebot {} @ {}", peer_id, peer_addr);
            }
            P2pWireMessage::MinedMicroBlock { block } => {
                if miner::verify_micro_block(&block, false) {
                    println!("[P2P-PoW] Peer-MicroBlock #{} von {} verifiziert!", block.height, block.miner_address);
                }
            },
        }
    }
    count
}


fn run_headless_miner(wallet_file: &str, difficulty_bits: u8) {
    let mut state = NodeState::load_or_init(wallet_file);
    println!("====================================================");
    println!(" AFK Full-Node Headless PoW-Miner (v0.5.0)");
    println!(" Wallet:     {}", state.wallet.public_address);
    println!(" Difficulty: {}-Bit | Epochen-Slot: 15 Min. (900s)", difficulty_bits);
    println!("====================================================");

    let mut last_slot: u64 = 0;
    loop {
        let now_sec = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|d| d.as_secs())
            .unwrap_or(0);
        let current_slot = now_sec / miner::MAINNET_EPOCH_SEC;

        if current_slot <= last_slot {
            std::thread::sleep(std::time::Duration::from_secs(2));
            continue;
        }

        let next_height = state.current_epoch + 1;
        let root = miner::compute_payload_root(&[format!(
            "cli_slot:{current_slot}:height:{next_height}:miner:{}",
            state.wallet.public_address
        )]);

        if let Some(block) = miner::mine_micro_block(
            current_slot,
            next_height,
            &state.last_block_hash,
            &root,
            &state.wallet.public_address,
            difficulty_bits.clamp(10, 24),
            1,
            500_000,
            None,
        ) {
            last_slot = block.epoch_slot;
            state.current_epoch = block.height;
            state.last_block_hash = block.block_hash.clone();
            state.wallet.liquid_balance_micro += block.reward_micro;
            state.save(wallet_file);

            let wire = P2pWireMessage::MinedMicroBlock { block: block.clone() };
            let _ = P2pNetwork::send_to_addr("127.0.0.1:9005", &wire);

            println!(
                "[BLOCK #{}] Hash: {}... | Reward: +{} | Gesamt: {}",
                block.height,
                &block.block_hash[..16],
                format_time(block.reward_micro),
                format_time(state.wallet.liquid_balance_micro)
            );
        }
    }
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.iter().any(|a| a == "--mine") {
        let diff = args
            .windows(2)
            .find(|w| w[0] == "--difficulty")
            .and_then(|w| w[1].parse::<u8>().ok())
            .unwrap_or(miner::DEFAULT_DIFFICULTY_BITS);
        run_headless_miner("afk_node_wallet.json", diff);
        return;
    }
    let args: Vec<String> = env::args().collect();

    if args.iter().any(|a| a == "--generate-creator-wallet") {
        let creator = AfkWallet::generate();
        println!("============================================================");
        println!("  OFFLINE CREATOR-WALLET ERZEUGT (SICHER AUFBEWAHREN!)");
        println!("============================================================");
        println!("Public Address : {}", creator.public_address);
        println!("Spend Secret   : {}", creator.spend_secret);
        println!("View Secret    : {}", creator.view_secret);
        println!("============================================================");

        if let Ok(json) = serde_json::to_string_pretty(&creator) {
            let _ = fs::write("creator_wallet_secret.json", json);
            println!("Geheime Keys gespeichert in: ~/afk_chain/creator_wallet_secret.json");
        }

        if let Ok(genesis_raw) = fs::read_to_string("genesis.json") {
            if let Ok(mut genesis_val) = serde_json::from_str::<serde_json::Value>(&genesis_raw) {
                genesis_val["creator_wallet"] = serde_json::Value::String(creator.public_address.clone());
                if let Ok(updated_genesis) = serde_json::to_string_pretty(&genesis_val) {
                    let _ = fs::write("genesis.json", updated_genesis);
                    println!("genesis.json erfolgreich mit deiner Creator-Adresse aktualisiert!");
                }
            }
        }
        return;
    }
    let port: u16 = args.get(1).and_then(|s| s.parse().ok()).unwrap_or(9000);
    let bootstrap_target = args.get(2).cloned();
    let wallet_file = format!("afk_wallet_{}.json", port);
    let db_file = format!("afk_history_{}.db", port);
    let role = if port == 9000 {
        NodeRole::DesktopArchive
    } else {
        NodeRole::Smartphone
    };

    let mut state = NodeState::load_or_init(&wallet_file);
    let mut store = ChainStorage::new(&db_file, 1).expect("SQLite-Datenbank konnte nicht geöffnet werden");
    let mut net = P2pNetwork::with_port(&format!("AFK_Node_{}", port), port, role.clone());
    let inbox = Arc::new(Mutex::new(Vec::new()));
    P2pNetwork::start_listener(net.listen_addr.clone(), Arc::clone(&inbox))

        .expect("TCP-Listener konnte nicht gestartet werden");

    if std::env::args().nth(2).is_none() {
        let seeds = P2pNetwork::resolve_dns_seeds();
        println!("[DNS-SEED] Suche Einstiegs-Nodes ({} gefunden)...", seeds.len());
        for seed in seeds {
            if !seed.ends_with(&format!(":{}", port)) {
                let hello = P2pWireMessage::Hello {
                    peer: network::PeerInfo {
                        peer_id: net.local_peer_id.clone(),
                        multiaddr: net.listen_addr.clone(),
                        role: net.local_role.clone(),
                        protocol_version: 1,
                    },
                    current_epoch: state.current_epoch,
                };
                if P2pNetwork::send_to_addr(&seed, &hello) {
                    let pid = format!("Seed_{}", seed);
                    net.active_peers.push(network::PeerInfo {
                        peer_id: pid,
                        multiaddr: seed.clone(),
                        role: net.local_role.clone(),
                        protocol_version: 1,
                    });
                    println!("[DNS-SEED] Automatisch verbunden mit {}", seed);
                }
            }
        }
    }

    println!("============================================================");
    println!("  AFK BLOCKCHAIN — TIMECOIN (TIME) — LIVE P2P-NODE (PORT {})", port);
    println!("  Rolle: {:?} | DB: {}", role, db_file);
    println!("============================================================");

    if let Some(target_addr) = bootstrap_target {
        let hello = P2pWireMessage::Hello {
            peer: PeerInfo {
                peer_id: net.local_peer_id.clone(),
                multiaddr: net.listen_addr.clone(),
                role,
                protocol_version: 1,
            },
            current_epoch: state.current_epoch,
        };
        if P2pNetwork::send_to_addr(&target_addr, &hello) {
            net.add_discovered_peer(PeerInfo {
                peer_id: format!("Peer_{}", target_addr),
                multiaddr: target_addr.clone(),
                role: NodeRole::DesktopArchive,
                protocol_version: 1,
            });
            println!("[P2P] Erfolgreich mit Bootstrap-Peer {} verbunden!", target_addr);
        } else {
            println!("[P2P] Hinweis: Peer {} aktuell nicht erreichbar.", target_addr);
        }
    }

    loop {
        process_inbox(&inbox, &mut net, &mut state, &mut store, &wallet_file);
        println!(
            "\n--- Epoche: #{} | Peers: {} | Verfügbar: {} | Tresor: {} ---",
            state.current_epoch,
            net.active_peers.len(),
            format_time(state.wallet.liquid_balance_micro),
            format_time(state.wallet.total_balance_micro() - state.wallet.liquid_balance_micro)
        );
        println!("[1] Wallet-Details & verbundene P2P-Peers anzeigen");
        println!("[2] Neue 15-Min.-Epoche erzeugen & an Peers senden (Broadcast)");
        println!("[3] TimeCoin (TIME) an Peer-Adresse oder Stealth-Adresse senden");
        println!("[4] Time-Lock-Spar-Tresor anlegen (3, 6 oder 12 Monate)");
        println!("[5] Errungenschaften, verdientes TIME & eingesparte Bildschirmzeit anzeigen");
        println!("[6] P2P-Posteingang abrufen (Sync) / Block aus DB prüfen");
        println!("[0] Speichern & Beenden");

        match read_input("\nAuswahl: ").as_str() {
            "1" => {
                println!("\nNode-Adresse (TCP) : {}", net.listen_addr);
                println!("Wallet-Adresse     : {}", state.wallet.public_address);
                println!("Verfügbar (Liquid) : {}", format_time(state.wallet.liquid_balance_micro));
                println!("Gesamtguthaben     : {}", format_time(state.wallet.total_balance_micro()));
                if net.active_peers.is_empty() {
                    println!("Verbundene Peers   : Keine");
                } else {
                    println!("Verbundene Peers   :");
                    for p in &net.active_peers {
                        println!("  - {} @ {} ({:?})", p.peer_id, p.multiaddr, p.role);
                    }
                }
            }
            "2" => { process_inbox(&inbox, &mut net, &mut state, &mut store, &wallet_file);
                let ep_str = read_input("Offline-Epochen (1=1,0x | 4=1,5x | 8=2,0x | 16=2,5x, Standard 16): ");
                let offline_epochs: u64 = ep_str.parse::<u64>().unwrap_or(16).max(1);
                let mult = streak_multiplier_num(offline_epochs) as f64 / 2.0;
                state.current_epoch += 1;
                let unlocked = state.wallet.release_matured_vaults(state.current_epoch);
                if unlocked > 0 {
                    println!("Tresor-Fälligkeit erreicht! {} freigegeben.", format_time(unlocked));
                }
                let base_target = (u64::MAX / 100) * 35;
                let mut winners = Vec::new();
                let reward_earned;
                if let Some(vrf_hash) = check_vrf_win(
                    &state.last_block_hash,
                    &state.wallet.public_address,
                    offline_epochs,
                    base_target,
                ) {
                    winners.push(WinnerProof {
                        wallet: state.wallet.public_address.clone(),
                        offline_epochs,
                        vrf_hash,
                        historical_block_proof: format!("proof_epoch_{}", state.current_epoch - 1),
hardware_attestation: "strongbox_local_ok".into(),
});
reward_earned = 32_000_000;
println!("HAUPTGEWINN ({:.1}x)! +0,32000000 TIME gewonnen!", mult);
} else {
let (_, non_winner_pool) = get_epoch_pools(state.current_epoch, 0);
reward_earned = calculate_non_winner_share(non_winner_pool, 1_000);
println!("Nicht-Gewinner-Anteil ({:.1}x): +{}", mult, format_time(reward_earned));
}
state.wallet.liquid_balance_micro += reward_earned;
let now = SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default().as_secs();
let mut block = Block {
epoch: state.current_epoch,
timestamp: now,
prev_hash: state.last_block_hash.clone(),
transactions: vec![],
main_winners: winners,
lazy_claims: vec![],
active_standby_count: 1_000,
hash: String::new(),
};
block.hash = block.calculate_hash();
block.validate().expect("Block-Validierung fehlgeschlagen");
let _ = store.push_block(block.clone(), 90, true);
state.last_block_hash = block.hash.clone();state.save(&wallet_file);
let sent_peers = net.broadcast_block(&block);
println!(
"Block #{} gespeichert & an {} verbundene P2P-Peers gesendet!",
block.epoch, sent_peers
);
}
"3" => { process_inbox(&inbox, &mut net, &mut state, &mut store, &wallet_file);
let target_wallet = read_input("\nEmpfänger-Wallet-Adresse (leer lassen für Zufalls-Stealth): ");
let receiver = if target_wallet.is_empty() {
let r = AfkWallet::generate();
AfkWallet::create_stealth_output(&r.view_secret).one_time_address
} else {
target_wallet
};
let amount_str = read_input("Betrag in TIME senden (z. B. 10): ");
let amount_time: f64 = match amount_str.parse() {
Ok(v) if v > 0.0 => v,
_ => {
println!("Ungültiger Betrag.");
continue;
}
};
let amount_micro = (amount_time * MICRO_UNIT as f64) as u64;
if amount_micro > state.wallet.liquid_balance_micro {
println!("Nicht genügend verfügbares Guthaben.");
continue;
}
state.nonce += 1;
                let mut tx = Transaction {
                    sender: state.wallet.public_address.clone(),
                    sender_pubkey: state.wallet.public_key_hex.clone(),
                    receiver: receiver.clone(),
                    amount_micro,
                    nonce: state.nonce,
                    is_active_fullnode: true,
                    signature: String::new(),
                    stealth_output: None,
                };
                if let Err(e) = tx.sign_with_wallet(&state.wallet) {
                    println!("Signatur-Fehler: {}", e);
                    continue;
                }
                println!("Ed25519-Signatur      : {}...", &tx.signature[..24]);
let fees = tx.calculate_split(state.current_epoch, TOTAL_MINTING_EPOCHS);
state.wallet.liquid_balance_micro -= amount_micro;
state.save(&wallet_file);
println!("Empfänger-Adresse     : {}", receiver);
println!("Empfänger erhält (99,90%): {}", format_time(fees.receiver_amount));
if let Some(routed) = net.route_transaction(tx, true, 1) {
println!("Dandelion++ P2P-Versand : Phase {:?} -> {:?}", routed.phase, routed.target_peers);
} else {
println!("Hinweis: Lokal verbucht (noch keine aktiven P2P-Peers verbunden).");
}
}
"4" => {
let amount_str = read_input("\nBetrag für Time-Lock-Tresor in TIME: ");
let amount_time: f64 = match amount_str.parse() {
Ok(v) if v > 0.0 => v,
_ => continue,
};
let duration = match read_input("Laufzeit (3, 6 oder 12 Monate): ").as_str() {
"3" => LockDurationMonths::Three,
"6" => LockDurationMonths::Six,
"12" => LockDurationMonths::Twelve,
_ => continue,
};
match state.wallet.lock_in_vault((amount_time * MICRO_UNIT as f64) as u64, duration, state.current_epoch) {
Ok(v) => {
state.save(&wallet_file);
println!("Tresor {} gesperrt bis Epoche #{}.", v.id, v.unlock_epoch);
}
Err(e) => println!("Fehler: {}", e),
}
}
"5" => {
let total_epochs = state.current_epoch.max((state.qualified_days_this_month as u64) * 8);
let total_earned = state.wallet.total_balance_micro();
let summary = evaluate_achievements(
total_epochs,
16,
state.wallet.vaults.len(),
total_earned,
);
let hours = summary.saved_screen_minutes / 60;
let mins = summary.saved_screen_minutes % 60;
let time_formatted = format!(
"{}.{:08}",
summary.total_time_earned_micro / MICRO_UNIT,
summary.total_time_earned_micro % MICRO_UNIT
);
println!("\n=== Deine Errungenschaften & Bilanz ===");
println!("Verdientes TIME           : {} TIME", time_formatted);
println!("Eingesparte Bildschirmzeit: {} Std. {} Min.", hours, mins);
println!(
"Meilensteine              : {}/{} freigeschaltet\n",
summary.unlocked_count, summary.total_count
);
for a in summary.achievements {
let status = if a.unlocked { "[X]" } else { "[ ]" };
println!("{} {} ({}) - {}", status, a.title, a.progress_text, a.description);
}
}
"6" => {
let synced = process_inbox(&inbox, &mut net, &mut state, &mut store, &wallet_file);
println!("{} neue P2P-Nachrichten verarbeitet.", synced);
let ep_str = read_input("Block-Nummer aus lokaler SQLite-DB laden (oder Enter): ");
if let Ok(ep) = ep_str.parse::<u64>() {
if let Ok(Some(b)) = store.load_block(ep) {
println!("Block #{} | Hash: {} | Gültig: {}", b.epoch, b.hash, b.validate().is_ok());
}
}
}
"0" => {
state.save(&wallet_file);
println!("Gespeichert in {}. Beendet.", wallet_file);
break;
}
_ => println!("Ungültige Auswahl."),
}
}
}
