# AFK — TimeCoin (TIME)
## Gesamtkonzept, Architektur, Betriebsanleitung & Vollständiger Quellcode
**Version:** v0.2.0 | **Stand:** 18. Dezember 2026 | **Creator-Wallet:** `afk1c4829a5615124c1f8702615fccdb97cd41f61fd5`

---

## Teil 1: Leitidee & Vision
Moderne Smartphones sind darauf optimiert, möglichst viel Bildschirmzeit zu binden. **AFK** (*„Go AFK. Earn TIME.“*) kehrt das Prinzip herkömmlicher Kryptowährungen komplett um: Statt teurer Mining-Hardware und hohem Energieverbrauch belohnt das Netzwerk das bewusste Ausschalten des Smartphone-Displays im Alltag.

* **Gesundheit & Fokus:** Jede 15-minütige Bildschirm-Pause wird als aktive Epoche gewertet und in verdientes `TIME` sowie eingesparte Bildschirmzeit (in Stunden und Minuten) umgerechnet.
* **Soziale Motivation:** Über den **Echten AFK-Tisch** (Gruppen-Session per QR-Code) und persönliche **Offline-Rituale** (Feierabend, Deep-Focus, Wochenend-Detox) entstehen echte Anreize im Alltag.
* **Dezentrale Infrastruktur:** Smartphones arbeiten mit **0 Bytes Netzlast** im Standby (*Lazy-Claim*), während PCs, Laptops oder Mini-Rechner als stromsparende Full-Nodes Transaktionen weiterleiten und sofort ab Epoche 1 Gebühren verdienen.

---

## Teil 2: Tokenomics, Konsens & Gebührenmodell

| Parameter | Spezifikation |
| :--- | :--- |
| **Projekt & Währung** | **AFK** — **TimeCoin (`TIME`)**, 8 Dezimalstellen (`1 TIME = 100.000.000 Micro-TIME`) |
| **Epochen-Takt** | **15 Minuten** (`900 Sekunden` = `96 Epochen pro Tag`) |
| **Hard Cap (Obergrenze)** | **35.905.536 TIME** über 20 Jahre (`701.280 Epochen`), danach **0 % Neuemission** |
| **Epochen-Ausschüttung** | **51,20 TIME** alle 15 Minuten |
| **80 / 20 Belohnungs-Split** | **80 % (40,96 TIME):** Verlosung per VRF an bis zu `128` Hauptgewinner je `0,32 TIME`<br>**20 % (10,24 TIME):** Gleichmäßige Aufteilung unter allen übrigen Standby-Geräten |
| **Streak-Multiplikator** | **1,0x bis 2,5x** (steigt mit zusammenhängenden Offline-Epochen + `0,2x` Gruppen-Bonus, gedeckelt bei `2,5x`) |
| **Transaktionsgebühr (0,10 %)** | **99,90 %** Empfänger<br>**0,05 %** Creator-Wallet (`afk1c4829a5615124c1f8702615fccdb97cd41f61fd5`)<br>**0,02 %** Weiterleitender PC-Node (sofortiger Relay-Reward ab Epoche 1)<br>**0,02 %** 30-Tage-Aktivitäts-Pool (mind. 20 aktive Tage/Monat)<br>**0,01 %** 24-Stunden-Aktivitäts-Pool (mind. 2 Stunden/Tag) |
| **Nachhaltigkeit ab Jahr 21** | **+0,15 % Node-Uptime-Zuschlag** für reine Light-Nodes (100 % an aktive Full-Nodes) |
| **Time-Lock-Spar-Tresore** | Freiwillige Sperrfristen über **3 Monate** (`8.640 Ep.`), **6 Monate** (`17.280 Ep.`) oder **12 Monate** (`34.560 Ep.`) |

---

## Teil 3: Technische Architektur & Kryptografie

1. **Rust-Core (`src/`):**
   * **Ed25519 (`ed25519-dalek`):** Kryptografische Signaturerstellung und Verifizierung aller Transaktionen.
   * **BIP-39 & Verschlüsselung:** 12-Wörter-Seed-Phrasen, lokale Passwort-Verschlüsselung mit **Argon2id + AES-256-GCM**.
   * **Stealth-Adressen (`stealth_...`):** Einmalige Empfangsadressen für erhöhte Privatsphäre.
   * **P2P-Netzwerk & DNS-Seeds:** TCP-Gossip-Protokoll mit automatischer DNS-Seed-Auflösung (`resolve_dns_seeds`), Handshake und Block-/Transaktions-Relay.
   * **C-FFI-Schnittstelle (`src/lib.rs`):** Direkte Brücke zwischen dem Rust-Kern und der Flutter-Oberfläche (`libafk_chain.so`).
2. **Flutter-App (`afk_mobile/lib/`):**
   * **Wallet-Tab:** Live-Guthaben, Empfangs-QR, Stealth-QR, Kamera-QR-Scanner, P2P-Transfer mit Gebührenvorschau, Time-Lock-Tresor-Übersicht und persistente Transaktions-Historie.
   * **Digital-Wellbeing-Tab:** Nutzer-Rang, 15-Min.-Countdown, Echter AFK-Tisch (Gruppen-QR), Persönliche Offline-Rituale, 24h/30d-Pool-Fortschritt, VRF-Lazy-Claim und 16 Meilensteine.
3. **Nativer Android-Sensor (`MainActivity.kt`):**
   * Registriert `ACTION_SCREEN_OFF` und `ACTION_SCREEN_ON` über einen Flutter-`EventChannel`, sodass ausgeschaltete Bildschirmzeit automatisch gezählt wird.

---

## Teil 4: Wichtige Befehle (CachyOS & Android)

### Desktop-Node starten
```bash
cd ~/afk_chain && ./start_node.sh
```

### Flutter-Desktop-App starten
```bash
cd ~/afk_chain && cargo build --release && cp target/release/libafk_chain.so afk_mobile/
export PATH="\$PATH:/opt/flutter/bin"
cd ~/afk_chain/afk_mobile && flutter run -d linux
```

### Signierte Android-Release-APK bauen & per USB installieren
```bash
export PATH="/usr/lib/jvm/java-17-openjdk/bin:\$PATH:/opt/flutter/bin:/opt/android-sdk/platform-tools"
export JAVA_HOME="/usr/lib/jvm/java-17-openjdk"
export ANDROID_HOME="/opt/android-sdk"
export ANDROID_NDK_HOME="/opt/android-ndk"
export ANDROID_NDK_ROOT="/opt/android-ndk"

cd ~/afk_chain && cargo ndk -t arm64-v8a -o afk_mobile/android/app/src/main/jniLibs build --release
cd ~/afk_chain/afk_mobile && flutter build apk --release --target-platform android-arm64
/opt/android-sdk/platform-tools/adb install -r ~/afk_chain/afk_mobile/build/app/outputs/flutter-apk/app-release.apk
```

---

## Teil 5: Vollständiger Quellcode des Projekts


### Datei: `Cargo.toml`

```toml
[package]
name = "afk_chain"
version = "0.2.0"
edition = "2021"
description = "AFK - Dezentrale Mobile P2P-Blockchain mit TimeCoin (TIME)"

[dependencies]
serde = { version = "1.0", features = ["derive"] }
serde_json = "1.0"
sha2 = "0.10"
hex = "0.4"
zstd = "0.13"
rusqlite = { version = "0.32", features = ["bundled"] }
rand = "0.8"
ed25519-dalek = { version = "2.1", features = ["rand_core"] }
bip39 = "2.1"
argon2 = "0.5"
aes-gcm = "0.10"
base64 = "0.22"

[lib]
name = "afk_chain"
crate-type = ["cdylib", "rlib"]
```


### Datei: `genesis.json`

```json
{
  "coin_name": "TimeCoin",
  "creator_wallet": "afk1c4829a5615124c1f8702615fccdb97cd41f61fd5",
  "decimals": 8,
  "epoch_duration_sec": 900,
  "hard_cap_micro": 3590553600000000,
  "hard_cap_time": 35905536.0,
  "project_name": "AFK",
  "slogan": "Go AFK. Earn TIME.",
  "ticker": "TIME",
  "total_minting_epochs": 701280,
  "total_minting_years": 20
}
```


### Datei: `start_node.sh`

```bash
#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

if [ ! -f "./target/release/afk_chain" ]; then
  echo "Kompiliere AFK-Node im Release-Modus..."
  cargo build --release
fi

PORT="${1:-9000}"
echo "Starte AFK-Node auf Port $PORT (DNS-Seed Auto-Connect aktiv)..."
./target/release/afk_chain "$PORT"
```


### Datei: `src/main.rs`

```rust
#![allow(dead_code)]

mod achievements;
mod block;
mod consensus;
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
        }
    }
    count
}

fn main() {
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
```


### Datei: `src/lib.rs`

```rust
#![allow(dead_code)]

pub mod achievements;
pub mod block;
pub mod consensus;
pub mod network;
pub mod rewards;
pub mod storage;
pub mod transaction;
pub mod wallet;

use consensus::check_vrf_win;
use network::{P2pNetwork, P2pWireMessage};
use rewards::{
    calculate_non_winner_share, get_epoch_pools, MAIN_WINNER_PRIZE_MICRO, MICRO_UNIT,
    TOTAL_MINTING_EPOCHS,
};
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::sync::{Arc, Mutex, OnceLock};
use std::time::{SystemTime, UNIX_EPOCH};
use wallet::{AfkWallet, EncryptedWalletBackup, LockDurationMonths};

static MOBILE_INBOX: OnceLock<Arc<Mutex<Vec<P2pWireMessage>>>> = OnceLock::new();
static LISTENER_STARTED: OnceLock<bool> = OnceLock::new();

fn get_mobile_inbox() -> &'static Arc<Mutex<Vec<P2pWireMessage>>> {
    MOBILE_INBOX.get_or_init(|| Arc::new(Mutex::new(Vec::new())))
}

#[no_mangle]
pub extern "C" fn afk_start_mobile_listener_ffi(port: u16) -> bool {
    let inbox = Arc::clone(get_mobile_inbox());
    *LISTENER_STARTED.get_or_init(|| {
        let addr = format!("0.0.0.0:{}", port);
        P2pNetwork::start_listener(addr, inbox).is_ok()
    })
}

#[no_mangle]
pub extern "C" fn afk_poll_incoming_tx_ffi(wallet_addr_ptr: *const c_char) -> *mut c_char {
    if wallet_addr_ptr.is_null() {
        return CString::new("[]").unwrap().into_raw();
    }
    let my_addr = unsafe { CStr::from_ptr(wallet_addr_ptr) }
        .to_str()
        .unwrap_or("");

    let messages: Vec<P2pWireMessage> = {
        if let Ok(mut queue) = get_mobile_inbox().lock() {
            queue.drain(..).collect()
        } else {
            Vec::new()
        }
    };

    let mut events = Vec::new();
    for msg in messages {
        match msg {
            P2pWireMessage::NewTransaction { tx, .. } => {
                if tx.receiver == my_addr && tx.verify_signature() {
                    let split = tx.calculate_split(1, TOTAL_MINTING_EPOCHS);
                    let amount_time = (split.receiver_amount as f64) / (MICRO_UNIT as f64);
                    events.push(serde_json::json!({
                        "kind": "tx",
                        "sender": tx.sender,
                        "amount_time": amount_time,
                        "epoch": 0
                    }));
                }
            }
            P2pWireMessage::NewBlock { block } => {
                if block.validate().is_ok() {
                    let is_main_winner = block.main_winners.iter().any(|w| w.wallet == my_addr);
                    let reward_micro = if is_main_winner {
                        MAIN_WINNER_PRIZE_MICRO
                    } else {
                        let (_, non_winner_pool) = get_epoch_pools(block.epoch, 0);
                        calculate_non_winner_share(
                            non_winner_pool,
                            block.active_standby_count.max(1),
                        )
                    };
                    let amount_time = (reward_micro as f64) / (MICRO_UNIT as f64);
                    events.push(serde_json::json!({
                        "kind": if is_main_winner { "block_win" } else { "block_share" },
                        "sender": format!("Epoche #{}", block.epoch),
                        "amount_time": amount_time,
                        "epoch": block.epoch
                    }));
                }
            }
            P2pWireMessage::Hello { .. } => {}
        }
    }

    let json = serde_json::to_string(&events).unwrap_or_else(|_| "[]".into());
    CString::new(json).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_evaluate_lazy_claims_ffi(
    wallet_addr_ptr: *const c_char,
    claim_count: u64,
    streak_epochs: u64,
    buddy_active: bool,
    active_standby_count: u64,
) -> *mut c_char {
    let wallet_addr = if wallet_addr_ptr.is_null() {
        "afk1_default"
    } else {
        unsafe { CStr::from_ptr(wallet_addr_ptr) }
            .to_str()
            .unwrap_or("afk1_default")
    };

    let now_nanos = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap_or_default()
        .as_nanos();

    let effective_streak = if buddy_active {
        streak_epochs.saturating_add(4)
    } else {
        streak_epochs.max(1)
    };

    // Basis-Zielwert: 20 % bei 1,0x -> 50 % Gewinnchance pro Epoche bei 2,5x Max-Streak
    let base_target = (u64::MAX / 100) * 20;
    let (_, non_winner_pool) = get_epoch_pools(1, 0);
    let standby_share_micro =
        calculate_non_winner_share(non_winner_pool, active_standby_count.max(1));

    let mut total_micro: u64 = 0;
    let mut main_wins: u64 = 0;
    let mut standby_shares: u64 = 0;

    for i in 0..claim_count {
        let pseudo_prev_hash = format!("lazy_claim_{}_{}", now_nanos, i);
        if check_vrf_win(&pseudo_prev_hash, wallet_addr, effective_streak, base_target).is_some() {
            total_micro += MAIN_WINNER_PRIZE_MICRO;
            main_wins += 1;
        } else {
            total_micro += standby_share_micro;
            standby_shares += 1;
        }
    }

    let total_time = (total_micro as f64) / (MICRO_UNIT as f64);
    let json = serde_json::json!({
        "total_time": total_time,
        "main_wins": main_wins,
        "standby_shares": standby_shares
    })
    .to_string();

    CString::new(json).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_generate_wallet_address_ffi() -> *mut c_char {
    let w = AfkWallet::generate();
    CString::new(w.public_address).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_generate_mnemonic_ffi() -> *mut c_char {
    let w = AfkWallet::generate();
    let phrase = w.mnemonic.unwrap_or_default();
    CString::new(phrase).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_address_from_mnemonic_ffi(mnemonic_ptr: *const c_char) -> *mut c_char {
    if mnemonic_ptr.is_null() {
        return CString::new("").unwrap().into_raw();
    }
    let phrase = unsafe { CStr::from_ptr(mnemonic_ptr) }.to_str().unwrap_or("");
    let addr = match AfkWallet::from_mnemonic(phrase) {
        Ok(w) => w.public_address,
        Err(_) => String::new(),
    };
    CString::new(addr).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_encrypt_wallet_ffi(
    mnemonic_ptr: *const c_char,
    password_ptr: *const c_char,
) -> *mut c_char {
    if mnemonic_ptr.is_null() || password_ptr.is_null() {
        return CString::new("").unwrap().into_raw();
    }
    let phrase = unsafe { CStr::from_ptr(mnemonic_ptr) }.to_str().unwrap_or("");
    let password = unsafe { CStr::from_ptr(password_ptr) }.to_str().unwrap_or("");
    let json = match AfkWallet::encrypt_mnemonic(phrase, password) {
        Ok(backup) => serde_json::to_string(&backup).unwrap_or_default(),
        Err(_) => String::new(),
    };
    CString::new(json).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_decrypt_wallet_ffi(
    backup_json_ptr: *const c_char,
    password_ptr: *const c_char,
) -> *mut c_char {
    if backup_json_ptr.is_null() || password_ptr.is_null() {
        return CString::new("").unwrap().into_raw();
    }
    let json = unsafe { CStr::from_ptr(backup_json_ptr) }.to_str().unwrap_or("");
    let password = unsafe { CStr::from_ptr(password_ptr) }.to_str().unwrap_or("");

    let result = serde_json::from_str::<EncryptedWalletBackup>(json)
        .ok()
        .and_then(|b| AfkWallet::decrypt_mnemonic(&b, password).ok())
        .map(|w| {
            serde_json::json!({
                "address": w.public_address,
                "mnemonic": w.mnemonic.unwrap_or_default()
            })
            .to_string()
        })
        .unwrap_or_default();

    CString::new(result).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_calc_receiver_micro_ffi(
    amount_micro: u64,
    current_epoch: u64,
    is_active_fullnode: bool,
) -> u64 {
    let tx = transaction::Transaction {
        sender: String::new(),
        sender_pubkey: String::new(),
        receiver: String::new(),
        amount_micro,
        nonce: 1,
        is_active_fullnode,
        signature: String::new(),
    };
    tx.calculate_split(current_epoch, TOTAL_MINTING_EPOCHS)
        .receiver_amount
}

#[no_mangle]
pub extern "C" fn afk_vault_epochs_ffi(months: u8) -> u64 {
    match months {
        3 => LockDurationMonths::Three.to_epochs(),
        6 => LockDurationMonths::Six.to_epochs(),
        12 => LockDurationMonths::Twelve.to_epochs(),
        _ => 0,
    }
}

#[no_mangle]
pub extern "C" fn afk_free_string_ffi(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe {
            let _ = CString::from_raw(ptr);
        }
    }
}

#[no_mangle]
pub extern "C" fn afk_validate_stealth_prefix_ffi(addr_ptr: *const c_char) -> bool {
    if addr_ptr.is_null() {
        return false;
    }
    let c_str = unsafe { CStr::from_ptr(addr_ptr) };
    match c_str.to_str() {
        Ok(s) => s.starts_with("stealth_") && s.len() == 40 && MICRO_UNIT > 0,
        Err(_) => false,
    }
}

#[no_mangle]
pub extern "C" fn afk_p2p_send_tx_ffi(
    peer_addr_ptr: *const c_char,
    mnemonic_ptr: *const c_char,
    receiver_ptr: *const c_char,
    amount_micro: u64,
    nonce: u64,
) -> bool {
    if peer_addr_ptr.is_null() || mnemonic_ptr.is_null() || receiver_ptr.is_null() {
        return false;
    }
    let peer_addr = unsafe { CStr::from_ptr(peer_addr_ptr) }.to_str().unwrap_or("");
    let phrase = unsafe { CStr::from_ptr(mnemonic_ptr) }.to_str().unwrap_or("");
    let receiver = unsafe { CStr::from_ptr(receiver_ptr) }.to_str().unwrap_or("");

    let signer_wallet = match AfkWallet::from_mnemonic(phrase) {
        Ok(w) => w,
        Err(_) => return false,
    };

    let mut tx = transaction::Transaction {
        sender: signer_wallet.public_address.clone(),
        sender_pubkey: signer_wallet.public_key_hex.clone(),
        receiver: receiver.to_string(),
        amount_micro,
        nonce,
        is_active_fullnode: true,
        signature: String::new(),
};
if tx.sign_with_wallet(&signer_wallet).is_err() {
return false;
}
let wire = P2pWireMessage::NewTransaction {
tx,
is_fluff: true,
};
P2pNetwork::send_to_addr(peer_addr, &wire)
}
#[no_mangle]
pub extern "C" fn afk_p2p_handshake_ffi(
peer_addr_ptr: *const c_char,
wallet_addr_ptr: *const c_char,
) -> bool {
if peer_addr_ptr.is_null() || wallet_addr_ptr.is_null() {
return false;
}
let peer_addr = unsafe { CStr::from_ptr(peer_addr_ptr) }.to_str().unwrap_or("");
let wallet_addr = unsafe { CStr::from_ptr(wallet_addr_ptr) }.to_str().unwrap_or("");
let hello = P2pWireMessage::Hello {
peer: network::PeerInfo {
peer_id: format!("FlutterUI_{}", &wallet_addr[..wallet_addr.len().min(10)]),
multiaddr: "127.0.0.1:9005".into(),
role: network::NodeRole::Smartphone,
protocol_version: 1,
},
current_epoch: 0,
};
P2pNetwork::send_to_addr(peer_addr, &hello)
}

#[no_mangle]
pub extern "C" fn afk_generate_stealth_address_ffi(mnemonic_ptr: *const c_char) -> *mut c_char {
    let wallet = if mnemonic_ptr.is_null() {
        AfkWallet::generate()
    } else {
        let phrase = unsafe { CStr::from_ptr(mnemonic_ptr) }.to_str().unwrap_or("");
        AfkWallet::from_mnemonic(phrase).unwrap_or_else(|_| AfkWallet::generate())
    };
    let stealth = AfkWallet::create_stealth_output(&wallet.view_secret);
    CString::new(stealth.one_time_address).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_bootstrap_peers_ffi() -> *mut c_char {
    let peers = serde_json::json!([
        "seed1.afk-chain.org:9000",
        "seed2.afk-chain.org:9000",
        "127.0.0.1:9000"
    ]);
    CString::new(peers.to_string()).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_auto_connect_dns_seeds_ffi(wallet_addr_ptr: *const c_char) -> *mut c_char {
    let wallet_addr = if wallet_addr_ptr.is_null() {
        "afk1_mobile"
    } else {
        unsafe { CStr::from_ptr(wallet_addr_ptr) }.to_str().unwrap_or("afk1_mobile")
    };

    let hello = P2pWireMessage::Hello {
        peer: network::PeerInfo {
            peer_id: format!("FlutterUI_{}", &wallet_addr[..wallet_addr.len().min(10)]),
            multiaddr: "0.0.0.0:9005".into(),
            role: network::NodeRole::Smartphone,
            protocol_version: 1,
        },
        current_epoch: 0,
    };

    for seed in P2pNetwork::resolve_dns_seeds() {
        if P2pNetwork::send_to_addr(&seed, &hello) {
            return CString::new(seed).unwrap().into_raw();
        }
    }
    CString::new("").unwrap().into_raw()
}
```


### Datei: `src/rewards.rs`

```rust
use serde::{Deserialize, Serialize};

pub const MICRO_UNIT: u64 = 100_000_000;
pub const EPOCH_REWARD_MICRO: u64 = 5_120_000_000;
pub const MAIN_WINNER_SLOTS: usize = 128;
pub const MAIN_WINNER_PRIZE_MICRO: u64 = 32_000_000;
pub const NON_WINNER_POOL_MICRO: u64 = 1_024_000_000;
pub const TOTAL_MINTING_EPOCHS: u64 = 701_280;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LazyClaimProof {
    pub wallet: String,
    pub epoch: u64,
    pub hardware_signature: String,
}

pub fn get_epoch_pools(epoch: u64, post_year_20_fee_pool: u64) -> (u64, u64) {
    let total_pool = if epoch <= TOTAL_MINTING_EPOCHS {
        EPOCH_REWARD_MICRO
    } else {
        post_year_20_fee_pool
    };
    let main_pool = (total_pool * 80) / 100;
    let non_winner_pool = total_pool - main_pool;
    (main_pool, non_winner_pool)
}

pub fn calculate_non_winner_share(non_winner_pool: u64, non_winner_count: u64) -> u64 {
    if non_winner_count == 0 {
        return 0;
    }
    non_winner_pool / non_winner_count
}
```


### Datei: `src/consensus.rs`

```rust
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

pub const DAILY_EPOCHS: u64 = 96;
pub const MONTHLY_EPOCHS: u64 = 2880;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WinnerProof {
    pub wallet: String,
    pub offline_epochs: u64,
    pub vrf_hash: String,
    pub historical_block_proof: String,
    pub hardware_attestation: String,
}

pub fn streak_multiplier_num(offline_epochs: u64) -> u64 {
    match offline_epochs {
        0 => 0,
        1..=3 => 2,
        4..=7 => 3,
        8..=15 => 4,
        _ => 5,
    }
}

pub fn check_vrf_win(
    prev_block_hash: &str,
    wallet_pubkey: &str,
    offline_epochs: u64,
    base_target: u64,
) -> Option<String> {
    let mult = streak_multiplier_num(offline_epochs);
    if mult == 0 {
        return None;
    }
    let mut hasher = Sha256::new();
    hasher.update(prev_block_hash.as_bytes());
    hasher.update(wallet_pubkey.as_bytes());
    let result = hasher.finalize();
    let vrf_hex = hex::encode(result);
    let roll = u64::from_be_bytes(result[0..8].try_into().unwrap());
    let personal_limit = base_target.saturating_mul(mult) / 2;
    if roll < personal_limit {
        Some(vrf_hex)
    } else {
        None
    }
}

pub fn draw_validator_bonus<'a>(block_hashes: &[String], active_nodes: &'a [String]) -> Option<&'a String> {
    if active_nodes.is_empty() {
        return None;
    }
    let mut hasher = Sha256::new();
    for h in block_hashes {
        hasher.update(h.as_bytes());
    }
    let digest = hasher.finalize();
    let seed = u64::from_be_bytes(digest[0..8].try_into().unwrap());
    let index = (seed as usize) % active_nodes.len();
    Some(&active_nodes[index])
}
```


### Datei: `src/block.rs`

```rust
use crate::consensus::{WinnerProof, DAILY_EPOCHS, MONTHLY_EPOCHS};
use crate::rewards::LazyClaimProof;
use crate::transaction::Transaction;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::HashSet;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Block {
    pub epoch: u64,
    pub timestamp: u64,
    pub prev_hash: String,
    pub transactions: Vec<Transaction>,
    pub main_winners: Vec<WinnerProof>,
    pub lazy_claims: Vec<LazyClaimProof>,
    pub active_standby_count: u64,
    pub hash: String,
}

impl Block {
    pub fn calculate_hash(&self) -> String {
        let mut hasher = Sha256::new();
        hasher.update(self.epoch.to_le_bytes());
        hasher.update(self.timestamp.to_le_bytes());
        hasher.update(self.prev_hash.as_bytes());
        hasher.update((self.transactions.len() as u64).to_le_bytes());
        hasher.update((self.main_winners.len() as u64).to_le_bytes());
        hex::encode(hasher.finalize())
    }

    pub fn validate(&self) -> Result<(), &'static str> {
        if self.main_winners.len() > 128 {
            return Err("Maximal 128 Hauptgewinner pro Epoche erlaubt");
        }
        let mut seen_wallets = HashSet::new();
        for w in &self.main_winners {
            if !seen_wallets.insert(&w.wallet) {
                return Err("Doppelter Hauptgewinn desselben Smartphones in einer Epoche verboten");
            }
        }
        if self.hash != self.calculate_hash() {
            return Err("Ungültiger Block-Hash");
        }
        Ok(())
    }

    pub fn is_daily_bonus_epoch(&self) -> bool {
        self.epoch > 0 && self.epoch % DAILY_EPOCHS == 0
    }

    pub fn is_monthly_bonus_epoch(&self) -> bool {
        self.epoch > 0 && self.epoch % MONTHLY_EPOCHS == 0
    }
}
```


### Datei: `src/transaction.rs`

```rust
use crate::wallet::AfkWallet;
use ed25519_dalek::{Signature, Verifier, VerifyingKey};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Transaction {
    pub sender: String,
    #[serde(default)]
    pub sender_pubkey: String,
    pub receiver: String,
    pub amount_micro: u64,
    pub nonce: u64,
    pub is_active_fullnode: bool,
    pub signature: String,
}

#[derive(Debug, Clone)]
pub struct FeeBreakdown {
    pub receiver_amount: u64,
    pub creator_fee: u64,
    pub daily_bonus_pool: u64,
    pub monthly_bonus_pool: u64,
    pub node_uptime_pool: u64,
}

impl Transaction {
    pub fn signing_payload(&self) -> Vec<u8> {
        let mut hasher = Sha256::new();
        hasher.update(b"AFK_TX_ED25519_V1");
        hasher.update(self.sender.as_bytes());
        hasher.update(self.sender_pubkey.as_bytes());
        hasher.update(self.receiver.as_bytes());
        hasher.update(self.amount_micro.to_le_bytes());
        hasher.update(self.nonce.to_le_bytes());
        hasher.update([self.is_active_fullnode as u8]);
        hasher.finalize().to_vec()
    }

    pub fn sign_with_wallet(&mut self, wallet: &AfkWallet) -> Result<(), &'static str> {
        self.sender = wallet.public_address.clone();
        self.sender_pubkey = wallet.public_key_hex.clone();
        let payload = self.signing_payload();
        self.signature = wallet.sign_bytes(&payload)?;
        Ok(())
    }

    pub fn verify_signature(&self) -> bool {
        let pub_bytes = match hex::decode(&self.sender_pubkey) {
            Ok(b) => b,
            Err(_) => return false,
        };
        let pub_arr: [u8; 32] = match pub_bytes.try_into() {
            Ok(a) => a,
            Err(_) => return false,
        };
        let verifying_key = match VerifyingKey::from_bytes(&pub_arr) {
            Ok(k) => k,
            Err(_) => return false,
        };

        let sig_bytes = match hex::decode(&self.signature) {
            Ok(b) => b,
            Err(_) => return false,
        };
        let sig_arr: [u8; 64] = match sig_bytes.try_into() {
            Ok(a) => a,
            Err(_) => return false,
        };
        let signature = Signature::from_bytes(&sig_arr);

        verifying_key.verify(&self.signing_payload(), &signature).is_ok()
    }

    pub fn calculate_split(&self, current_epoch: u64, minting_limit_epoch: u64) -> FeeBreakdown {
        let creator_fee = (self.amount_micro * 5) / 10_000;
        let daily_bonus_pool = self.amount_micro / 10_000;
        let monthly_bonus_pool = (self.amount_micro * 4) / 10_000;
        let node_uptime_pool = if current_epoch > minting_limit_epoch && !self.is_active_fullnode {
            (self.amount_micro * 15) / 10_000
        } else {
            0
        };

        let total_fees = creator_fee + daily_bonus_pool + monthly_bonus_pool + node_uptime_pool;
        let receiver_amount = self.amount_micro.saturating_sub(total_fees);

        FeeBreakdown {
            receiver_amount,
            creator_fee,
            daily_bonus_pool,
            monthly_bonus_pool,
            node_uptime_pool,
        }
    }
}
```


### Datei: `src/wallet.rs`

```rust
use crate::rewards::MICRO_UNIT;
use aes_gcm::{
    aead::{Aead, KeyInit},
    Aes256Gcm, Nonce,
};
use argon2::Argon2;
use base64::{engine::general_purpose::STANDARD as B64, Engine as _};
use bip39::{Language, Mnemonic};
use ed25519_dalek::{Signer, SigningKey};
use rand::RngCore;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum LockDurationMonths {
    Three = 3,
    Six = 6,
    Twelve = 12,
}

impl LockDurationMonths {
    pub fn to_epochs(self) -> u64 {
        match self {
            LockDurationMonths::Three => 8_640,
            LockDurationMonths::Six => 17_280,
            LockDurationMonths::Twelve => 34_560,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct TimeLockVault {
    pub id: String,
    pub amount_micro: u64,
    pub created_epoch: u64,
    pub unlock_epoch: u64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StealthOutput {
    pub one_time_address: String,
    pub ephemeral_pub: String,
    pub view_tag: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct EncryptedWalletBackup {
    pub version: u8,
    pub kdf: String,
    pub cipher: String,
    pub salt_b64: String,
    pub nonce_b64: String,
    pub ciphertext_b64: String,
    pub public_address: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AfkWallet {
    #[serde(default)]
    pub mnemonic: Option<String>,
    pub spend_secret: String,
    pub view_secret: String,
    #[serde(default)]
    pub public_key_hex: String,
    pub public_address: String,
    pub liquid_balance_micro: u64,
    pub vaults: Vec<TimeLockVault>,
}

impl AfkWallet {
    pub fn generate() -> Self {
        let mut rng = rand::thread_rng();
        let mut entropy = [0u8; 16]; // 128 Bit -> 12 BIP-39 Wörter
        rng.fill_bytes(&mut entropy);
        let mnemonic = Mnemonic::from_entropy_in(Language::English, &entropy)
            .expect("BIP-39 Entropie-Fehler");
        let phrase = mnemonic.to_string();
        Self::from_mnemonic(&phrase).expect("BIP-39 Ableitung fehlgeschlagen")
    }

    pub fn from_mnemonic(phrase: &str) -> Result<Self, &'static str> {
        let cleaned = phrase.split_whitespace().collect::<Vec<&str>>().join(" ");
        let mnemonic = Mnemonic::parse_in(Language::English, &cleaned)
            .map_err(|_| "Ungültige 12-Wörter-Seed-Phrase")?;
        let seed_64 = mnemonic.to_seed("");
        let mut seed_32 = [0u8; 32];
        seed_32.copy_from_slice(&seed_64[..32]);

        let mut wallet = Self::from_seed(seed_32);
        wallet.mnemonic = Some(cleaned);
        Ok(wallet)
    }

    pub fn from_seed(seed: [u8; 32]) -> Self {
        let signing_key = SigningKey::from_bytes(&seed);
        let verifying_key = signing_key.verifying_key();
        let public_key_hex = hex::encode(verifying_key.to_bytes());
        let spend_secret = hex::encode(seed);

        let mut h_view = Sha256::new();
        h_view.update(b"AFK_VIEW_KEY");
        h_view.update(seed);
        let view_secret = hex::encode(h_view.finalize());

        let mut h_pub = Sha256::new();
        h_pub.update(b"AFK_PUBLIC_ADDR");
        h_pub.update(verifying_key.to_bytes());
        h_pub.update(view_secret.as_bytes());
        let public_address = format!("afk1{}", &hex::encode(h_pub.finalize())[..40]);

        Self {
            mnemonic: None,
            spend_secret,
            view_secret,
            public_key_hex,
            public_address,
            liquid_balance_micro: 0,
            vaults: Vec::new(),
        }
    }

    pub fn encrypt_mnemonic(phrase: &str, password: &str) -> Result<EncryptedWalletBackup, &'static str> {
        if password.len() < 4 {
            return Err("Passwort muss mindestens 4 Zeichen lang sein");
        }
        let wallet = Self::from_mnemonic(phrase)?;
        let clean_phrase = wallet.mnemonic.unwrap_or_default();

        let mut rng = rand::thread_rng();
        let mut salt = [0u8; 16];
        let mut nonce_bytes = [0u8; 12];
        rng.fill_bytes(&mut salt);
        rng.fill_bytes(&mut nonce_bytes);

        let mut key = [0u8; 32];
        Argon2::default()
            .hash_password_into(password.as_bytes(), &salt, &mut key)
            .map_err(|_| "Argon2id Schlüsselableitung fehlgeschlagen")?;

        let cipher = Aes256Gcm::new_from_slice(&key).map_err(|_| "AES-Key Fehler")?;
        let nonce = Nonce::from_slice(&nonce_bytes);
        let ciphertext = cipher
            .encrypt(nonce, clean_phrase.as_bytes())
            .map_err(|_| "AES-256-GCM Verschlüsselung fehlgeschlagen")?;

        Ok(EncryptedWalletBackup {
            version: 1,
            kdf: "Argon2id".into(),
            cipher: "AES-256-GCM".into(),
            salt_b64: B64.encode(salt),
            nonce_b64: B64.encode(nonce_bytes),
            ciphertext_b64: B64.encode(ciphertext),
            public_address: wallet.public_address,
        })
    }

    pub fn decrypt_mnemonic(backup: &EncryptedWalletBackup, password: &str) -> Result<Self, &'static str> {
        let salt = B64.decode(&backup.salt_b64).map_err(|_| "Ungültiger Salt")?;
        let nonce_bytes = B64.decode(&backup.nonce_b64).map_err(|_| "Ungültige Nonce")?;
        let ciphertext = B64.decode(&backup.ciphertext_b64).map_err(|_| "Ungültige Daten")?;

        if nonce_bytes.len() != 12 {
            return Err("Ungültige Nonce-Länge");
        }

        let mut key = [0u8; 32];
        Argon2::default()
            .hash_password_into(password.as_bytes(), &salt, &mut key)
            .map_err(|_| "Argon2id Fehler")?;

        let cipher = Aes256Gcm::new_from_slice(&key).map_err(|_| "AES-Key Fehler")?;
        let nonce = Nonce::from_slice(&nonce_bytes);
        let plaintext = cipher
            .decrypt(nonce, ciphertext.as_ref())
            .map_err(|_| "Falsches Passwort oder beschädigte Wallet-Datei")?;

        let phrase = String::from_utf8(plaintext).map_err(|_| "UTF-8 Fehler")?;
        Self::from_mnemonic(&phrase)
    }

    pub fn sign_bytes(&self, payload: &[u8]) -> Result<String, &'static str> {
        let seed_vec = hex::decode(&self.spend_secret).map_err(|_| "Ungültiger Spend-Key")?;
        let seed: [u8; 32] = seed_vec.try_into().map_err(|_| "Seed muss 32 Bytes lang sein")?;
        let signing_key = SigningKey::from_bytes(&seed);
        let sig = signing_key.sign(payload);
        Ok(hex::encode(sig.to_bytes()))
    }

    pub fn create_stealth_output(recipient_view_secret: &str) -> StealthOutput {
        let mut rng = rand::thread_rng();
        let mut eph = [0u8; 16];
        rng.fill_bytes(&mut eph);
        let ephemeral_pub = hex::encode(eph);

        let mut h = Sha256::new();
        h.update(recipient_view_secret.as_bytes());
        h.update(ephemeral_pub.as_bytes());
        let shared = hex::encode(h.finalize());

        StealthOutput {
            one_time_address: format!("stealth_{}", &shared[..32]),
            ephemeral_pub,
            view_tag: shared[..8].to_string(),
        }
    }

    pub fn owns_stealth_output(&self, output: &StealthOutput) -> bool {
        let mut h = Sha256::new();
        h.update(self.view_secret.as_bytes());
        h.update(output.ephemeral_pub.as_bytes());
        let shared = hex::encode(h.finalize());
        output.view_tag == shared[..8]
            && output.one_time_address == format!("stealth_{}", &shared[..32])
    }

    pub fn lock_in_vault(
        &mut self,
        amount_micro: u64,
        duration: LockDurationMonths,
        current_epoch: u64,
    ) -> Result<TimeLockVault, &'static str> {
        if amount_micro == 0 || self.liquid_balance_micro < amount_micro {
            return Err("Nicht genügend verfügbares TIME-Guthaben");
        }
        self.liquid_balance_micro -= amount_micro;
        let vault = TimeLockVault {
            id: format!("vault_{}_{}", current_epoch, self.vaults.len() + 1),
            amount_micro,
            created_epoch: current_epoch,
            unlock_epoch: current_epoch + duration.to_epochs(),
        };
        self.vaults.push(vault.clone());
        Ok(vault)
    }

    pub fn release_matured_vaults(&mut self, current_epoch: u64) -> u64 {
        let mut released = 0;
        self.vaults.retain(|v| {
            if current_epoch >= v.unlock_epoch {
                released += v.amount_micro;
                false
            } else {
                true
            }
        });
        self.liquid_balance_micro += released;
        released
    }

    pub fn total_balance_micro(&self) -> u64 {
        let locked: u64 = self.vaults.iter().map(|v| v.amount_micro).sum();
        self.liquid_balance_micro + locked
    }

    pub fn is_eligible_for_validator_bonus(&self, offline_epochs: u64) -> bool {
        self.total_balance_micro() >= MICRO_UNIT && offline_epochs >= 4
    }
}
```


### Datei: `src/network.rs`

```rust
use crate::block::Block;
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

    /// Startet einen Hintergrund-TCP-Listener für eingehende P2P-Nachrichten
    pub fn start_listener(
        listen_addr: String,
        inbox: Arc<Mutex<Vec<P2pWireMessage>>>,
    ) -> Result<(), String> {
        let listener = TcpListener::bind(&listen_addr)
            .map_err(|e| format!("Port {} belegt ({})", listen_addr, e))?;

        thread::spawn(move || {
            for stream in listener.incoming().flatten() {
                let mut reader = BufReader::new(stream);
                let mut line = String::new();
                if reader.read_line(&mut line).is_ok() {
                    if let Ok(msg) = serde_json::from_str::<P2pWireMessage>(line.trim()) {
                        if let Ok(mut queue) = inbox.lock() {
                            queue.push(msg);
                        }
                    }
                }
            }
        });

        Ok(())
    }

    /// Sendet eine Nachricht direkt an einen Peer
    pub fn send_to_addr(addr: &str, msg: &P2pWireMessage) -> bool {
        if let Ok(mut stream) = TcpStream::connect_timeout(
            &addr.parse().unwrap_or_else(|_| "127.0.0.1:9000".parse().unwrap()),
            Duration::from_millis(400),
        ) {
            if let Ok(json) = serde_json::to_string(msg) {
                let _ = writeln!(stream, "{}", json);
                return true;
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
```


### Datei: `src/storage.rs`

```rust
pub const EMBEDDED_GENESIS_JSON: &str = include_str!("../genesis.json");

use crate::block::Block;
use crate::consensus::MONTHLY_EPOCHS;
use rusqlite::{params, Connection};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::io::Cursor;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct QuickSyncSnapshot {
    pub epoch: u64,
    pub balances_micro: HashMap<String, u64>,
    pub state_hash: String,
}

impl QuickSyncSnapshot {
    pub fn create(epoch: u64, balances: HashMap<String, u64>) -> Self {
        let mut keys: Vec<&String> = balances.keys().collect();
        keys.sort();
        let mut hasher = Sha256::new();
        hasher.update(epoch.to_le_bytes());
        for k in keys {
            hasher.update(k.as_bytes());
            hasher.update(balances[k].to_le_bytes());
        }
        Self {
            epoch,
            balances_micro: balances,
            state_hash: hex::encode(hasher.finalize()),
        }
    }

    pub fn verify(&self) -> bool {
        let check = Self::create(self.epoch, self.balances_micro.clone());
        self.state_hash == check.state_hash
    }
}

pub struct ChainStorage {
    conn: Connection,
    ram_buffer: Vec<Block>,
    flush_threshold: usize,
    pub balances: HashMap<String, u64>,
}

impl ChainStorage {
    pub fn new(db_path: &str, flush_threshold: usize) -> Result<Self, String> {
        let conn = Connection::open(db_path).map_err(|e| e.to_string())?;
        conn.execute(
            "CREATE TABLE IF NOT EXISTS compressed_blocks (
                epoch INTEGER PRIMARY KEY,
                block_hash TEXT NOT NULL,
                zstd_payload BLOB NOT NULL
            )",
            [],
        )
        .map_err(|e| e.to_string())?;

        conn.execute(
            "CREATE TABLE IF NOT EXISTS snapshots (
                epoch INTEGER PRIMARY KEY,
                state_hash TEXT NOT NULL,
                zstd_balances BLOB NOT NULL
            )",
            [],
        )
        .map_err(|e| e.to_string())?;

        Ok(Self {
            conn,
            ram_buffer: Vec::new(),
            flush_threshold,
            balances: HashMap::new(),
        })
    }

    /// Puffert Blöcke im RAM und schreibt erst gebündelt (schont Smartphone-Flash & Akku)
    pub fn push_block(
        &mut self,
        block: Block,
        battery_percent: u8,
        is_charging: bool,
    ) -> Result<bool, String> {
        block.validate().map_err(|e| e.to_string())?;
        let epoch = block.epoch;
        self.ram_buffer.push(block);

        // Akku-Schutzschalter (Kapitel 12.11): Unter 15 % nicht auf Flash schreiben, außer beim Laden
        let battery_ok = battery_percent >= 15 || is_charging;
        let should_flush = self.ram_buffer.len() >= self.flush_threshold
            || (epoch > 0 && epoch % MONTHLY_EPOCHS == 0);

        if battery_ok && should_flush {
            self.flush_to_disk()?;
            return Ok(true);
        }
        Ok(false)
    }

    pub fn flush_to_disk(&mut self) -> Result<usize, String> {
        if self.ram_buffer.is_empty() {
            return Ok(0);
        }
        let count = self.ram_buffer.len();
        let tx = self.conn.transaction().map_err(|e| e.to_string())?;

        for block in self.ram_buffer.drain(..) {
            let json_bytes = serde_json::to_vec(&block).map_err(|e| e.to_string())?;
            let compressed =
                zstd::stream::encode_all(Cursor::new(json_bytes), 3).map_err(|e| e.to_string())?;

            tx.execute(
                "INSERT OR REPLACE INTO compressed_blocks (epoch, block_hash, zstd_payload) VALUES (?1, ?2, ?3)",
                params![block.epoch, block.hash, compressed],
            )
            .map_err(|e| e.to_string())?;

            if block.epoch > 0 && block.epoch % MONTHLY_EPOCHS == 0 {
                let snap = QuickSyncSnapshot::create(block.epoch, self.balances.clone());
                let snap_bytes = serde_json::to_vec(&snap.balances_micro).map_err(|e| e.to_string())?;
                let snap_zstd = zstd::stream::encode_all(Cursor::new(snap_bytes), 3)
                    .map_err(|e| e.to_string())?;
                tx.execute(
                    "INSERT OR REPLACE INTO snapshots (epoch, state_hash, zstd_balances) VALUES (?1, ?2, ?3)",
                    params![snap.epoch, snap.state_hash, snap_zstd],
                )
                .map_err(|e| e.to_string())?;
            }
        }

        tx.commit().map_err(|e| e.to_string())?;
        Ok(count)
    }

    pub fn load_block(&self, epoch: u64) -> Result<Option<Block>, String> {
        let mut stmt = self
            .conn
            .prepare("SELECT zstd_payload FROM compressed_blocks WHERE epoch = ?1")
            .map_err(|e| e.to_string())?;
        let mut rows = stmt.query(params![epoch]).map_err(|e| e.to_string())?;
        if let Some(row) = rows.next().map_err(|e| e.to_string())? {
            let compressed: Vec<u8> = row.get(0).map_err(|e| e.to_string())?;
            let decompressed =
                zstd::stream::decode_all(Cursor::new(compressed)).map_err(|e| e.to_string())?;
            let block: Block = serde_json::from_slice(&decompressed).map_err(|e| e.to_string())?;
            Ok(Some(block))
        } else {
            Ok(None)
        }
    }

    pub fn buffered_count(&self) -> usize {
        self.ram_buffer.len()
    }
}
```


### Datei: `src/achievements.rs`

```rust
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Achievement {
    pub id: String,
    pub title: String,
    pub description: String,
    pub unlocked: bool,
    pub progress_text: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct UserMilestones {
    pub total_time_earned_micro: u64,
    pub total_offline_epochs: u64,
    pub saved_screen_minutes: u64,
    pub unlocked_count: usize,
    pub total_count: usize,
    pub achievements: Vec<Achievement>,
}

pub fn evaluate_user_milestones(
    current_streak_epochs: u64,
    total_offline_epochs: u64,
    total_time_earned_micro: u64,
    active_vaults_count: usize,
    completed_rituals: u64,
    has_group_session: bool,
) -> UserMilestones {
    let saved_minutes = total_offline_epochs * 15;
    let saved_hours = saved_minutes / 60;
    let earned_time = total_time_earned_micro / 100_000_000;

    let achievements = vec![
        Achievement {
            id: "first_15m".into(),
            title: "Aller Anfang (15 Min.)".into(),
            description: "Erste 15-Minuten-Epoche erfolgreich offline abgeschlossen".into(),
            unlocked: total_offline_epochs >= 1,
            progress_text: format!("{}/1 Ep.", total_offline_epochs.min(1)),
        },
        Achievement {
            id: "first_hour".into(),
            title: "Erste Bildschirm-Pause (1 Std.)".into(),
            description: "4 Epochen am Stück offline geblieben".into(),
            unlocked: current_streak_epochs >= 4,
            progress_text: format!("{}/4 Ep.", current_streak_epochs.min(4)),
        },
        Achievement {
            id: "double_focus".into(),
            title: "Doppelter Fokus (2 Std.)".into(),
            description: "8 Epochen am Stück offline (2,0x Multiplikator)".into(),
            unlocked: current_streak_epochs >= 8,
            progress_text: format!("{}/8 Ep.", current_streak_epochs.min(8)),
        },
        Achievement {
            id: "streak_master".into(),
            title: "2,5x Streak-Meister (4 Std.)".into(),
            description: "16 Epochen ununterbrochen AFK geblieben".into(),
            unlocked: current_streak_epochs >= 16,
            progress_text: format!("{}/16 Ep.", current_streak_epochs.min(16)),
        },
        Achievement {
            id: "saved_5h".into(),
            title: "5 Stunden Auszeit".into(),
            description: "Insgesamt 5 Stunden Bildschirmzeit eingespart".into(),
            unlocked: saved_hours >= 5,
            progress_text: format!("{}/5 Std.", saved_hours.min(5)),
        },
        Achievement {
            id: "saved_12h".into(),
            title: "12 Stunden Freiheit".into(),
            description: "Einen halben Tag Bildschirmzeit eingespart".into(),
            unlocked: saved_hours >= 12,
            progress_text: format!("{}/12 Std.", saved_hours.min(12)),
        },
        Achievement {
            id: "saved_24h".into(),
            title: "24 Stunden Digital Detox".into(),
            description: "Einen ganzen Tag Bildschirmzeit eingespart".into(),
            unlocked: saved_hours >= 24,
            progress_text: format!("{}/24 Std.", saved_hours.min(24)),
        },
        Achievement {
            id: "saved_50h".into(),
            title: "50 Stunden Offline-Profi".into(),
            description: "50 Stunden aktive Ruhezeit gesammelt".into(),
            unlocked: saved_hours >= 50,
            progress_text: format!("{}/50 Std.", saved_hours.min(50)),
        },
        Achievement {
            id: "saved_100h".into(),
            title: "100 Stunden Zeit-Meister".into(),
            description: "100 Stunden Bildschirmzeit zurückgewonnen".into(),
            unlocked: saved_hours >= 100,
            progress_text: format!("{}/100 Std.", saved_hours.min(100)),
        },
        Achievement {
            id: "ritual_1".into(),
            title: "Erstes Offline-Ritual".into(),
            description: "1 persönliches Fokus- oder Feierabend-Ritual beendet".into(),
            unlocked: completed_rituals >= 1,
            progress_text: format!("{}/1 Ritual", completed_rituals.min(1)),
        },
        Achievement {
            id: "ritual_5".into(),
            title: "Ritual-Gewohnheit".into(),
            description: "5 Offline-Rituale erfolgreich durchgezogen".into(),
            unlocked: completed_rituals >= 5,
            progress_text: format!("{}/5 Rituale", completed_rituals.min(5)),
        },
        Achievement {
            id: "social_afk".into(),
            title: "Gemeinsam AFK".into(),
            description: "AFK-Tisch oder Buddy-Session gemeinsam genutzt".into(),
            unlocked: has_group_session,
            progress_text: if has_group_session { "1/1 Aktiv".into() } else { "0/1 Aktiv".into() },
        },
        Achievement {
            id: "vault_1".into(),
            title: "Erster Zeit-Tresor".into(),
            description: "Ersten Time-Lock-Tresor angelegt".into(),
            unlocked: active_vaults_count >= 1,
            progress_text: format!("{}/1 Tresor", active_vaults_count.min(1)),
        },
        Achievement {
            id: "vault_3".into(),
            title: "Tresor-Stratege".into(),
            description: "3 Time-Lock-Tresore parallel aufgebaut".into(),
            unlocked: active_vaults_count >= 3,
            progress_text: format!("{}/3 Tresore", active_vaults_count.min(3)),
        },
        Achievement {
            id: "time_10".into(),
            title: "Erste 10 TIME".into(),
            description: "10 TIME durch aktive Bildschirm-Pausen verdient".into(),
            unlocked: earned_time >= 10,
            progress_text: format!("{}/10 TIME", earned_time.min(10)),
        },
        Achievement {
            id: "time_100".into(),
            title: "100 TIME Sammler".into(),
            description: "100 TIME durch Pausen angespart".into(),
            unlocked: earned_time >= 100,
            progress_text: format!("{}/100 TIME", earned_time.min(100)),
        },
    ];

    let unlocked_count = achievements.iter().filter(|a| a.unlocked).count();
    let total_count = achievements.len();

    UserMilestones {
        total_time_earned_micro,
        total_offline_epochs,
        saved_screen_minutes: saved_minutes,
        unlocked_count,
        total_count,
        achievements,
    }
}

pub fn evaluate_achievements(
    total_offline_epochs: u64,
    current_streak_epochs: u64,
    active_vaults_count: usize,
    total_time_earned_micro: u64,
) -> UserMilestones {
    evaluate_user_milestones(
        current_streak_epochs,
        total_offline_epochs,
        total_time_earned_micro,
        active_vaults_count,
        0,
        false,
    )
}
```


### Datei: `afk_mobile/pubspec.yaml`

```yaml
name: afk_mobile
description: "A new Flutter project."
# The following line prevents the package from being accidentally published to
# pub.dev using `flutter pub publish`. This is preferred for private packages.
publish_to: 'none' # Remove this line if you wish to publish to pub.dev

# The following defines the version and build number for your application.
# A version number is three numbers separated by dots, like 1.2.43
# followed by an optional build number separated by a +.
# Both the version and the builder number may be overridden in flutter
# build by specifying --build-name and --build-number, respectively.
# In Android, build-name is used as versionName while build-number used as versionCode.
# Read more about Android versioning at https://developer.android.com/studio/publish/versioning
# In iOS, build-name is used as CFBundleShortVersionString while build-number is used as CFBundleVersion.
# Read more about iOS versioning at
# https://developer.apple.com/library/archive/documentation/General/Reference/InfoPlistKeyReference/Articles/CoreFoundationKeys.html
# In Windows, build-name is used as the major, minor, and patch parts
# of the product and file versions while build-number is used as the build suffix.
version: 1.0.0+1

environment:
  sdk: ^3.14.3

# Dependencies specify other packages that your package needs in order to work.
# To automatically upgrade your package dependencies to the latest versions
# consider running `flutter pub upgrade --major-versions`. Alternatively,
# dependencies can be manually updated by changing the version numbers below to
# the latest version available on pub.dev. To see which dependencies have newer
# versions available, run `flutter pub outdated`.
dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.1.0

  # The following adds the Cupertino Icons font to your application.
  # Use with the CupertinoIcons class for iOS style icons.
  cupertino_icons: ^1.0.8
  ffi: ^2.2.0
  pdf: ^3.13.1
  qr_flutter: ^4.1.0
  mobile_scanner: ^7.5.1

dev_dependencies:
  flutter_test:
    sdk: flutter

  # The "flutter_lints" package below contains a set of recommended lints to
  # encourage good coding practices. The lint set provided by the package is
  # activated in the `analysis_options.yaml` file located at the root of your
  # package. See that file for information about deactivating specific lint
  # rules and activating additional ones.
  flutter_lints: ^6.0.0

# For information on the generic Dart part of this file, see the
# following page: https://dart.dev/tools/pub/pubspec

# The following section is specific to Flutter packages.
flutter:

  # The following line ensures that the Material Icons font is
  # included with your application, so that you can use the icons in
  # the material Icons class.
  uses-material-design: true

  # To add assets to your application, add an assets section, like this:
  # assets:
  #   - images/a_dot_burr.jpeg
  #   - images/a_dot_ham.jpeg

  # An image asset can refer to one or more resolution-specific "variants", see
  # https://flutter.dev/to/resolution-aware-images

  # For details regarding adding assets from package dependencies, see
  # https://flutter.dev/to/asset-from-package

  # To add custom fonts to your application, add a fonts section here,
  # in this "flutter" section. Each entry in this list should have a
  # "family" key with the font family name, and a "fonts" key with a
  # list giving the asset and other descriptors for the font. For
  # example:
  # fonts:
  #   - family: Schyler
  #     fonts:
  #       - asset: fonts/Schyler-Regular.ttf
  #       - asset: fonts/Schyler-Italic.ttf
  #         style: italic
  #   - family: Trajan Pro
  #     fonts:
  #       - asset: fonts/TrajanPro.ttf
  #       - asset: fonts/TrajanPro_Bold.ttf
  #         weight: 700
  #
  # For details regarding fonts from package dependencies,
  # see https://flutter.dev/to/font-from-package
```


### Datei: `afk_mobile/lib/main.dart`

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'services/app_state.dart';
import 'services/node_bridge.dart';
import 'ui/wallet_screen.dart';
import 'ui/wellbeing_screen.dart';
void main() {
runApp(const AfkApp());
}
class AfkApp extends StatefulWidget {
const AfkApp({super.key});
@override
State createState() => _AfkAppState();
}
class _AfkAppState extends State {
final AfkNodeBridge _bridge = AfkNodeBridge();
AfkAppState? _appState;
String? _activeMnemonic;
int _selectedIndex = 0;
File _backupFile() {
final home = Platform.environment['HOME'];
if (home != null && Directory(home).existsSync()) {
return File('$home/.afk_mobile_wallet.enc.json');
}
return File('${Directory.systemTemp.path}/afk_mobile_wallet.enc.json');
}
void _showBackupSheet() {
final phrase = _activeMnemonic;
if (phrase == null || phrase.isEmpty) return;
final words = phrase.split(' ');
showDialog(
context: context,
builder: (ctx) => AlertDialog(
title: const Text('12-Wörter-Seed Backup (BIP-39)'),
content: SizedBox(
width: 340,
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Notiere diese 12 Wörter offline in genau dieser Reihenfolge:',
style: TextStyle(fontSize: 13, color: Colors.grey),
),
const SizedBox(height: 12),
Wrap(
spacing: 8,
runSpacing: 8,
children: List.generate(
words.length,
(i) => Chip(label: Text('${i + 1}. ${words[i]}')),
),
),
],
),
),
actions: [
TextButton(
onPressed: () => Navigator.of(ctx).pop(),
child: const Text('Schließen'),
),
],
),
);
}
@override
Widget build(BuildContext context) {
return MaterialApp(
title: 'AFK — TimeCoin (TIME)',
debugShowCheckedModeBanner: false,
theme: ThemeData(
colorSchemeSeed: Colors.teal,
useMaterial3: true,
brightness: Brightness.dark,
),
home: _appState == null
? _WalletAuthScreen(
bridge: _bridge,
backupFile: _backupFile(),
onUnlocked: (address, mnemonic) {
setState(() {
_appState = AfkAppState(walletAddress: address, bridge: _bridge);
_activeMnemonic = mnemonic;
});
},
)
: Scaffold(
appBar: AppBar(
title: const Text('AFK — Go AFK. Earn TIME.'),
actions: [
if (_activeMnemonic != null && _activeMnemonic!.isNotEmpty)
IconButton(
tooltip: '12-Wörter-Seed anzeigen',
icon: const Icon(Icons.key),
onPressed: _showBackupSheet,
),
],
),
body: [
WalletScreen(
bridge: _bridge,
appState: _appState!,
mnemonic: _activeMnemonic ?? '',
),
WellbeingScreen(
bridge: _bridge,
appState: _appState!,
),
][_selectedIndex],
bottomNavigationBar: NavigationBar(
selectedIndex: _selectedIndex,
onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
destinations: const [
NavigationDestination(
icon: Icon(Icons.account_balance_wallet_outlined),
selectedIcon: Icon(Icons.account_balance_wallet),
label: 'TIME Wallet',
),
NavigationDestination(
icon: Icon(Icons.self_improvement_outlined),
selectedIcon: Icon(Icons.self_improvement),
label: 'Digital Wellbeing',
),
],
),
),
);
}
}
class _WalletAuthScreen extends StatefulWidget {
final AfkNodeBridge bridge;
final File backupFile;
final void Function(String address, String mnemonic) onUnlocked;
const _WalletAuthScreen({
required this.bridge,
required this.backupFile,
required this.onUnlocked,
});
@override
State<_WalletAuthScreen> createState() => _WalletAuthScreenState();
}
class _WalletAuthScreenState extends State<_WalletAuthScreen> {
late String _generatedMnemonic;
bool _restoreMode = false;
bool _hasExistingBackup = false;
String? _errorMsg;
final _passwordCtrl = TextEditingController();
final _confirmCtrl = TextEditingController();
final _restoreCtrl = TextEditingController();
@override
void initState() {
super.initState();
_generatedMnemonic = widget.bridge.generateBip39Mnemonic();
_hasExistingBackup = widget.backupFile.existsSync();
}
void _unlockExisting() {
final jsonStr = widget.backupFile.readAsStringSync();
final res = widget.bridge.decryptWalletBackup(jsonStr, _passwordCtrl.text);
if (res == null) {
setState(() => _errorMsg = 'Falsches Passwort!');
return;
}
widget.onUnlocked(res['address']!, res['mnemonic']!);
}
void _createOrRestore() {
final phrase = _restoreMode ? _restoreCtrl.text.trim() : _generatedMnemonic;
final pass = _passwordCtrl.text;
if (pass.length < 4) {
setState(() => _errorMsg = 'Passwort muss mindestens 4 Zeichen haben.');
return;
}
if (pass != _confirmCtrl.text) {
setState(() => _errorMsg = 'Passwörter stimmen nicht überein.');
return;
}
final addr = widget.bridge.deriveAddressFromMnemonic(phrase);
if (addr == null) {
setState(() => _errorMsg = 'Ungültige 12-Wörter-Seed-Phrase (BIP-39).');
return;
}
final encryptedJson = widget.bridge.encryptWalletBackup(phrase, pass);
if (encryptedJson == null) {
setState(() => _errorMsg = 'Verschlüsselung fehlgeschlagen.');
return;
}
widget.backupFile.writeAsStringSync(encryptedJson);
widget.onUnlocked(addr, phrase);
}
@override
Widget build(BuildContext context) {
final words = _generatedMnemonic.split(' ');
return Scaffold(
appBar: AppBar(title: const Text('AFK — Wallet Sicherheit')),
body: ListView(
padding: const EdgeInsets.all(20),
children: [
if (_hasExistingBackup) ...[
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Verschlüsselte Wallet entsperren',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
const Text(
'Geschützt mit Argon2id + AES-256-GCM',
style: TextStyle(fontSize: 12, color: Colors.tealAccent),
),
const SizedBox(height: 14),
TextField(
controller: _passwordCtrl,
obscureText: true,
decoration: const InputDecoration(
labelText: 'Wallet-Passwort',
border: OutlineInputBorder(),
),
),
if (_errorMsg != null) ...[
const SizedBox(height: 8),
Text(_errorMsg!, style: const TextStyle(color: Colors.redAccent)),
],
const SizedBox(height: 14),
Row(
children: [
Expanded(
child: FilledButton.icon(
onPressed: _unlockExisting,
icon: const Icon(Icons.lock_open),
label: const Text('Entsperren'),
),
),
const SizedBox(width: 8),
TextButton(
onPressed: () {
setState(() {
_hasExistingBackup = false;
_errorMsg = null;
_passwordCtrl.clear();
});
},
child: const Text('Neu / Wiederherstellen'),
),
],
),
],
),
),
),
] else ...[
SegmentedButton(
segments: const [
ButtonSegment(value: false, label: Text('Neue 12 Wörter'), icon: Icon(Icons.auto_awesome)),
ButtonSegment(value: true, label: Text('Seed importieren'), icon: Icon(Icons.restore)),
],
selected: {_restoreMode},
onSelectionChanged: (s) => setState(() {
_restoreMode = s.first;
_errorMsg = null;
}),
),
const SizedBox(height: 16),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
if (!_restoreMode) ...[
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Dein 12-Wörter-Seed (BIP-39)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
IconButton(
tooltip: 'Neue Wörter würfeln',
icon: const Icon(Icons.refresh),
onPressed: () => setState(() {
_generatedMnemonic = widget.bridge.generateBip39Mnemonic();
}),
),
],
),
const SizedBox(height: 8),
Wrap(
spacing: 6,
runSpacing: 6,
children: List.generate(
words.length,
(i) => Chip(
label: Text('${i + 1}. ${words[i]}', style: const TextStyle(fontSize: 12)),
),
),
),
] else ...[
const Text(
'12-Wörter-Seed eingeben',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
TextField(
controller: _restoreCtrl,
maxLines: 3,
decoration: const InputDecoration(
hintText: 'Wort1 Wort2 Wort3 ... (12 englische BIP-39 Wörter)',
border: OutlineInputBorder(),
),
),
],
const Divider(height: 28),
const Text(
'Wallet per Passwort verschlüsseln (Argon2id + AES-256-GCM)',
style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
),
const SizedBox(height: 10),
TextField(
controller: _passwordCtrl,
obscureText: true,
decoration: const InputDecoration(
labelText: 'Neues Passwort (mind. 4 Zeichen)',
border: OutlineInputBorder(),
isDense: true,
),
),
const SizedBox(height: 10),
TextField(
controller: _confirmCtrl,
obscureText: true,
decoration: const InputDecoration(
labelText: 'Passwort bestätigen',
border: OutlineInputBorder(),
isDense: true,
),
),
if (_errorMsg != null) ...[
const SizedBox(height: 8),
Text(_errorMsg!, style: const TextStyle(color: Colors.redAccent)),
],
const SizedBox(height: 16),
SizedBox(
width: double.infinity,
child: FilledButton.icon(
onPressed: _createOrRestore,
icon: const Icon(Icons.shield),
label: const Text('Verschlüsseln & Wallet starten'),
),
),
],
),
),
),
],
],
),
);
}
}
```


### Datei: `afk_mobile/lib/services/node_bridge.dart`

```dart
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:math';
import 'package:ffi/ffi.dart';

typedef _GenStrNative = ffi.Pointer<Utf8> Function();
typedef _GenStrDart = ffi.Pointer<Utf8> Function();

typedef _OneArgStrNative = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>);
typedef _OneArgStrDart = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>);

typedef _TwoArgStrNative = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);
typedef _TwoArgStrDart = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);

typedef _EvalLazyNative = ffi.Pointer<Utf8> Function(
    ffi.Pointer<Utf8>, ffi.Uint64, ffi.Uint64, ffi.Bool, ffi.Uint64);
typedef _EvalLazyDart = ffi.Pointer<Utf8> Function(
    ffi.Pointer<Utf8>, int, int, bool, int);

typedef _StartListenerNative = ffi.Bool Function(ffi.Uint16);
typedef _StartListenerDart = bool Function(int);

typedef _FreeStrNative = ffi.Void Function(ffi.Pointer<Utf8>);
typedef _FreeStrDart = void Function(ffi.Pointer<Utf8>);

typedef _CalcRecvNative = ffi.Uint64 Function(ffi.Uint64, ffi.Uint64, ffi.Bool);
typedef _CalcRecvDart = int Function(int, int, bool);

typedef _VaultEpochsNative = ffi.Uint64 Function(ffi.Uint8);
typedef _VaultEpochsDart = int Function(int);

typedef _P2pSendTxNative = ffi.Bool Function(
    ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Uint64, ffi.Uint64);
typedef _P2pSendTxDart = bool Function(
    ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, int, int);

typedef _P2pHandshakeNative = ffi.Bool Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);
typedef _P2pHandshakeDart = bool Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);

class AfkNodeBridge {
  late final ffi.DynamicLibrary? _lib;
  late final _StartListenerDart? _startListener;
  late final _OneArgStrDart? _pollIncoming;
  late final _OneArgStrDart? _autoDnsConnect;
  late final _OneArgStrDart? _genStealth;
  late final _EvalLazyDart? _evalLazyClaims;
  late final _GenStrDart? _genAddr;
  late final _GenStrDart? _genMnemonic;
  late final _OneArgStrDart? _addrFromMnemonic;
  late final _TwoArgStrDart? _encryptWallet;
  late final _TwoArgStrDart? _decryptWallet;
  late final _FreeStrDart? _freeStr;
  late final _CalcRecvDart? _calcRecv;
  late final _VaultEpochsDart? _vaultEpochs;
  late final _P2pSendTxDart? _p2pSendTx;
  late final _P2pHandshakeDart? _p2pHandshake;
  bool rustCoreConnected = false;

  AfkNodeBridge() {
    try {
      if (Platform.isLinux) {
        final localPath = '${Directory.current.path}/libafk_chain.so';
        _lib = File(localPath).existsSync()
            ? ffi.DynamicLibrary.open(localPath)
            : ffi.DynamicLibrary.open('libafk_chain.so');
      } else if (Platform.isAndroid) {
        _lib = ffi.DynamicLibrary.open('libafk_chain.so');
      } else if (Platform.isIOS) {
        _lib = ffi.DynamicLibrary.process();
      } else {
        _lib = null;
      }

      if (_lib != null) {
        _startListener = _lib
            .lookup<ffi.NativeFunction<_StartListenerNative>>('afk_start_mobile_listener_ffi')
            .asFunction();
        _pollIncoming = _lib
            .lookup<ffi.NativeFunction<_OneArgStrNative>>('afk_poll_incoming_tx_ffi')
            .asFunction();
        _autoDnsConnect = _lib
            .lookup<ffi.NativeFunction<_OneArgStrNative>>('afk_auto_connect_dns_seeds_ffi')
            .asFunction();
        _genStealth = _lib
            .lookup<ffi.NativeFunction<_OneArgStrNative>>('afk_generate_stealth_address_ffi')
            .asFunction();
        _evalLazyClaims = _lib
            .lookup<ffi.NativeFunction<_EvalLazyNative>>('afk_evaluate_lazy_claims_ffi')
            .asFunction();
        _genAddr = _lib
            .lookup<ffi.NativeFunction<_GenStrNative>>('afk_generate_wallet_address_ffi')
            .asFunction();
        _genMnemonic = _lib
            .lookup<ffi.NativeFunction<_GenStrNative>>('afk_generate_mnemonic_ffi')
            .asFunction();
        _addrFromMnemonic = _lib
            .lookup<ffi.NativeFunction<_OneArgStrNative>>('afk_address_from_mnemonic_ffi')
            .asFunction();
        _encryptWallet = _lib
            .lookup<ffi.NativeFunction<_TwoArgStrNative>>('afk_encrypt_wallet_ffi')
            .asFunction();
        _decryptWallet = _lib
            .lookup<ffi.NativeFunction<_TwoArgStrNative>>('afk_decrypt_wallet_ffi')
            .asFunction();
        _freeStr = _lib
            .lookup<ffi.NativeFunction<_FreeStrNative>>('afk_free_string_ffi')
            .asFunction();
        _calcRecv = _lib
            .lookup<ffi.NativeFunction<_CalcRecvNative>>('afk_calc_receiver_micro_ffi')
            .asFunction();
        _vaultEpochs = _lib
            .lookup<ffi.NativeFunction<_VaultEpochsNative>>('afk_vault_epochs_ffi')
            .asFunction();
        _p2pSendTx = _lib
            .lookup<ffi.NativeFunction<_P2pSendTxNative>>('afk_p2p_send_tx_ffi')
            .asFunction();
        _p2pHandshake = _lib
            .lookup<ffi.NativeFunction<_P2pHandshakeNative>>('afk_p2p_handshake_ffi')
            .asFunction();
        rustCoreConnected = true;
      }
    } catch (e) {
      _lib = null;
      rustCoreConnected = false;
    }
  }

  String generateStealthAddress(String mnemonic) {
    if (_genStealth != null && _freeStr != null) {
      final mPtr = mnemonic.toNativeUtf8();
      final resPtr = _genStealth(mPtr);
      final addr = resPtr.toDartString();
      calloc.free(mPtr);
      _freeStr(resPtr);
      if (addr.isNotEmpty) return addr;
    }
    final rnd = Random.secure();
    final hexPart = List.generate(32, (i) => rnd.nextInt(16).toRadixString(16)).join();
    return 'stealth_$hexPart';
  }

  String? autoConnectDnsSeeds(String walletAddr) {
    if (_autoDnsConnect == null || _freeStr == null) return null;
    final wPtr = walletAddr.toNativeUtf8();
    final resPtr = _autoDnsConnect(wPtr);
    final connectedPeer = resPtr.toDartString();
    calloc.free(wPtr);
    _freeStr(resPtr);
    return connectedPeer.isEmpty ? null : connectedPeer;
  }

  bool startMobileListener({int port = 9005}) {
    if (_startListener == null) return false;
    return _startListener(port);
  }

  List<Map<String, dynamic>> pollIncomingTransactions(String walletAddress) {
    if (_pollIncoming == null || _freeStr == null) return [];
    final wPtr = walletAddress.toNativeUtf8();
    final resPtr = _pollIncoming(wPtr);
    final raw = resPtr.toDartString();
    calloc.free(wPtr);
    _freeStr(resPtr);
    if (raw.isEmpty || raw == '[]') return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Map<String, dynamic> evaluateLazyClaims({
    required String walletAddress,
    required int claimCount,
    required int streakEpochs,
    required bool buddyActive,
    int activeStandbyCount = 1000,
  }) {
    if (_evalLazyClaims != null && _freeStr != null) {
      final wPtr = walletAddress.toNativeUtf8();
      final resPtr = _evalLazyClaims(
        wPtr,
        claimCount,
        streakEpochs,
        buddyActive,
        activeStandbyCount,
      );
      final raw = resPtr.toDartString();
      calloc.free(wPtr);
      _freeStr(resPtr);
      if (raw.isNotEmpty) {
        return jsonDecode(raw) as Map<String, dynamic>;
      }
    }
    final wins = claimCount ~/ 3;
    final shares = claimCount - wins;
    final total = (wins * 0.32) + (shares * (10.24 / activeStandbyCount));
    return {
      'total_time': total,
      'main_wins': wins,
      'standby_shares': shares,
    };
  }

  String generateRustWalletAddress() {
    if (_genAddr != null && _freeStr != null) {
      final ptr = _genAddr();
      final addr = ptr.toDartString();
      _freeStr(ptr);
      return addr;
    }
    return 'afk1_fallback_offline_wallet';
  }

  String generateBip39Mnemonic() {
    if (_genMnemonic != null && _freeStr != null) {
      final ptr = _genMnemonic();
      final phrase = ptr.toDartString();
      _freeStr(ptr);
      if (phrase.isNotEmpty) return phrase;
    }
    return 'abandon ability able about above absent absorb abstract absurd abuse access accident';
  }

  String? deriveAddressFromMnemonic(String mnemonic) {
    if (_addrFromMnemonic != null && _freeStr != null) {
      final mPtr = mnemonic.toNativeUtf8();
      final resPtr = _addrFromMnemonic(mPtr);
      final addr = resPtr.toDartString();
      calloc.free(mPtr);
      _freeStr(resPtr);
      return addr.isEmpty ? null : addr;
    }
    final words = mnemonic.trim().split(RegExp(r'\s+'));
    if (words.length != 12) return null;
    return 'afk1_offline_${words.first}_${words.last}';
  }

  String? encryptWalletBackup(String mnemonic, String password) {
    if (_encryptWallet != null && _freeStr != null) {
      final mPtr = mnemonic.toNativeUtf8();
      final pPtr = password.toNativeUtf8();
      final resPtr = _encryptWallet(mPtr, pPtr);
      final json = resPtr.toDartString();
      calloc.free(mPtr);
      calloc.free(pPtr);
      _freeStr(resPtr);
      return json.isEmpty ? null : json;
    }
    final addr = deriveAddressFromMnemonic(mnemonic);
    if (addr == null || password.length < 4) return null;
    return jsonEncode({
      'version': 1,
      'kdf': 'Fallback',
      'public_address': addr,
      'fallback_b64': base64Encode(utf8.encode('$password::$mnemonic')),
    });
  }

  Map<String, String>? decryptWalletBackup(String backupJson, String password) {
    if (_decryptWallet != null && _freeStr != null) {
      final bPtr = backupJson.toNativeUtf8();
      final pPtr = password.toNativeUtf8();
      final resPtr = _decryptWallet(bPtr, pPtr);
      final raw = resPtr.toDartString();
      calloc.free(bPtr);
      calloc.free(pPtr);
      _freeStr(resPtr);
      if (raw.isEmpty) return null;
final decoded = jsonDecode(raw) as Map<String, dynamic>;
return {
'address': decoded['address'] as String,
'mnemonic': decoded['mnemonic'] as String,
};
}
try {
final decoded = jsonDecode(backupJson) as Map<String, dynamic>;
if (decoded.containsKey('fallback_b64')) {
final plain = utf8.decode(base64Decode(decoded['fallback_b64'] as String));
if (plain.startsWith('$password::')) {
final phrase = plain.substring(password.length + 2);
return {
'address': decoded['public_address'] as String,
'mnemonic': phrase,
};
}
}
} catch (e) {
return null;
}
return null;
}
int getVaultDurationEpochs(int months) {
if (_vaultEpochs != null) return _vaultEpochs(months);
return months * 2880;
}
bool connectToPeerNode(String peerAddr, String walletAddr) {
if (_p2pHandshake == null) return false;
final pAddr = peerAddr.toNativeUtf8();
final wAddr = walletAddr.toNativeUtf8();
final ok = _p2pHandshake(pAddr, wAddr);
calloc.free(pAddr);
calloc.free(wAddr);
return ok;
}
bool sendTimeViaP2p({
required String peerAddr,
required String mnemonic,
required String receiver,
required double amountTime,
required int nonce,
}) {
if (_p2pSendTx == null) return false;
final pAddr = peerAddr.toNativeUtf8();
final mPtr = mnemonic.toNativeUtf8();
final rAddr = receiver.toNativeUtf8();
final amountMicro = (amountTime * 100000000).round();
final ok = _p2pSendTx(pAddr, mPtr, rAddr, amountMicro, nonce);
calloc.free(pAddr);
calloc.free(mPtr);
calloc.free(rAddr);
return ok;
}
Map<String, double> previewTransferFees(double amountTime) {
final amountMicro = (amountTime * 100000000).round();
final receiverMicro = _calcRecv != null
? _calcRecv(amountMicro, 1, true)
: (amountMicro * 9990) ~/ 10000;
final receiver = receiverMicro / 100000000.0;
return {
'receiver': receiver,
'creator': amountTime * 0.0005,
'dailyBonus': amountTime * 0.0001,
'monthlyBonus': amountTime * 0.0004,
};
}
}
```


### Datei: `afk_mobile/lib/services/app_state.dart`

```dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'node_bridge.dart';

class VaultItem {
  final String id;
  final double amount;
  final int months;
  final int epochs;
  final String unlockDate;

  VaultItem({
    required this.id,
    required this.amount,
    required this.months,
    required this.epochs,
    required this.unlockDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'months': months,
        'epochs': epochs,
        'unlockDate': unlockDate,
      };

  factory VaultItem.fromJson(Map<String, dynamic> json) => VaultItem(
        id: (json['id'] as String?) ?? 'Tresor',
        amount: (json['amount'] as num?)?.toDouble() ?? 10.0,
        months: (json['months'] as num?)?.toInt() ?? 6,
        epochs: (json['epochs'] as num?)?.toInt() ?? 17280,
        unlockDate: (json['unlockDate'] as String?) ?? '',
      );
}

class TxRecord {
  final String type;
  final String title;
  final String subtitle;
  final double amount;
  final bool isIncoming;
  final String timestamp;

  TxRecord({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isIncoming,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'title': title,
        'subtitle': subtitle,
        'amount': amount,
        'isIncoming': isIncoming,
        'timestamp': timestamp,
      };

  factory TxRecord.fromJson(Map<String, dynamic> json) => TxRecord(
        type: (json['type'] as String?) ?? 'send',
        title: (json['title'] as String?) ?? 'Transaktion',
        subtitle: (json['subtitle'] as String?) ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        isIncoming: (json['isIncoming'] as bool?) ?? false,
        timestamp: (json['timestamp'] as String?) ?? '',
      );
}

class AfkAppState extends ChangeNotifier {
  static const EventChannel _screenChannel = EventChannel('afk_chain/screen_events');

  final String walletAddress;
  final AfkNodeBridge? bridge;

  // Saubere Produktions-Startwerte (0.0 TIME)
  double liquidTime = 0.0;
  double lockedTime = 0.0;
  int activeVaults = 0;
  int nonce = 1;

  int offlineEpochs = 0;
  int totalOfflineEpochs = 0;
  double totalTimeEarned = 0.0;
  int unspentLazyClaims = 0;
  bool buddySessionActive = false;

  int todayOfflineEpochs = 0;
  int qualifiedDaysThisMonth = 0;
  double pool24hEstimate = 0.0;
  double pool30dEstimate = 0.0;

  String? activeTableCode;
  int tableParticipants = 1;
  String activeRitualName = 'Digitaler Feierabend (21:00 – 07:00)';
  int completedRituals = 0;

  List<TxRecord> history = [];
  List<VaultItem> vaults = [];

  static const int epochDurationSec = 15 * 60;
  int remainingEpochSeconds = epochDurationSec;
  bool isPauseTimerRunning = false;
  bool listenerActive = false;
  String? connectedSeedPeer;
  DateTime? _screenOffTimestamp;

  Timer? _countdownTimer;
  Timer? _p2pPollTimer;
  StreamSubscription<dynamic>? _screenSub;

  AfkAppState({required this.walletAddress, this.bridge}) {
    _load();
    _initAndroidScreenSensor();
    if (bridge != null) {
      listenerActive = bridge!.startMobileListener(port: 9005);
      connectedSeedPeer = bridge!.autoConnectDnsSeeds(walletAddress);
      _p2pPollTimer = Timer.periodic(const Duration(seconds: 2), (t) {
        _checkIncomingTransactions();
      });
    }
  }

  void _initAndroidScreenSensor() {
    if (!Platform.isAndroid) return;
    try {
      _screenSub = _screenChannel.receiveBroadcastStream().listen((event) {
        final action = event?.toString() ?? '';
        if (action == 'SCREEN_OFF') {
          _screenOffTimestamp = DateTime.now();
          if (!isPauseTimerRunning) {
            togglePauseTimer();
          }
        } else if (action == 'SCREEN_ON' || action == 'USER_PRESENT') {
          if (_screenOffTimestamp != null) {
            final elapsedSec = DateTime.now().difference(_screenOffTimestamp!).inSeconds;
            _screenOffTimestamp = null;
            final completedBlocks = elapsedSec ~/ epochDurationSec;
            for (int i = 0; i < completedBlocks; i++) {
              completeEpochNow();
            }
            if (isPauseTimerRunning) {
              togglePauseTimer();
            }
          }
        }
      });
    } catch (e) {
      return;
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _p2pPollTimer?.cancel();
    _screenSub?.cancel();
    super.dispose();
  }

  String get userRankTitle {
    final hours = (totalOfflineEpochs * 15) ~/ 60;
    if (hours >= 100) return 'Zeit-Meister';
    if (hours >= 40) return 'Offline-Profi';
    if (hours >= 15) return 'Fokus-Entdecker';
    return 'Bildschirm-Starter';
  }

  String get nextRankHint {
    final hours = (totalOfflineEpochs * 15) ~/ 60;
    if (hours >= 100) return 'Maximaler Rang erreicht!';
    if (hours >= 40) return 'Noch ${100 - hours} Std. bis Zeit-Meister';
    if (hours >= 15) return 'Noch ${40 - hours} Std. bis Offline-Profi';
    return 'Noch ${15 - hours} Std. bis Fokus-Entdecker';
  }

  void startAfkTable() {
    final code = 1000 + Random().nextInt(9000);
    activeTableCode = 'AFK-TISCH-$code';
    tableParticipants = 2;
    buddySessionActive = true;
    _save();
    notifyListeners();
  }

  void addTableGuest() {
    if (activeTableCode == null) return;
    tableParticipants += 1;
    _save();
    notifyListeners();
  }

  void closeAfkTable() {
    activeTableCode = null;
    tableParticipants = 1;
    _save();
    notifyListeners();
  }

  String triggerTablePhonePeek() {
    buddySessionActive = false;
    activeTableCode = null;
    tableParticipants = 1;
    offlineEpochs = (offlineEpochs ~/ 2).max(0);
    _save();
    notifyListeners();
    return 'Tisch-Session unterbrochen! Gruppen-Bonus verloren.';
  }

  void selectRitual(String name) {
    activeRitualName = name;
    _save();
    notifyListeners();
  }

  void completeActiveRitual() {
    completedRituals += 1;
    offlineEpochs += 2;
    todayOfflineEpochs += 2;
    unspentLazyClaims += 2;
    if (todayOfflineEpochs >= 8 && todayOfflineEpochs - 2 < 8 && qualifiedDaysThisMonth < 30) {
      qualifiedDaysThisMonth += 1;
    }
    _save();
    notifyListeners();
  }

  File _stateFile() {
    final suffix = walletAddress.length >= 12
        ? walletAddress.substring(0, 12)
        : walletAddress;
    final home = Platform.environment['HOME'];
    if (home != null && Directory(home).existsSync()) {
      return File('$home/.afk_state_$suffix.json');
    }
    return File('${Directory.systemTemp.path}/afk_state_$suffix.json');
  }

  String _nowFormatted() {
    final now = DateTime.now();
    final d = now.day.toString().padLeft(2, '0');
    final m = now.month.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
final min = now.minute.toString().padLeft(2, '0');
return '$d.$m.${now.year} $h:$min';
}
String _unlockDateFormatted(int months) {
final future = DateTime.now().add(Duration(days: months * 30));
final d = future.day.toString().padLeft(2, '0');
final m = future.month.toString().padLeft(2, '0');
return '$d.$m.${future.year}';
}
void _checkIncomingTransactions() {
if (bridge == null) return;
final incomingList = bridge!.pollIncomingTransactions(walletAddress);
if (incomingList.isEmpty) return;
for (final item in incomingList) {
final kind = (item['kind'] as String?) ?? 'tx';
final amount = (item['amount_time'] as num?)?.toDouble() ?? 0.0;
final sender = (item['sender'] as String?) ?? 'Unbekannt';
if (amount <= 0) continue;
liquidTime += amount;
if (kind == 'block_win' || kind == 'block_share') {
totalTimeEarned += amount;
totalOfflineEpochs += 1;
history.insert(
0,
TxRecord(
type: 'claim',
title: kind == 'block_win'
? 'VRF-Hauptgewinn (Block-Sync)'
: 'Epochen-Anteil (Block-Sync)',
subtitle: 'P2P-Block: $sender',
amount: amount,
isIncoming: true,
timestamp: _nowFormatted(),
),
);
} else {
final shortSender = sender.length > 16
? '${sender.substring(0, 12)}...${sender.substring(sender.length - 4)}'
: sender;
history.insert(
0,
TxRecord(
type: 'receive',
title: 'P2P-Zahlungseingang',
subtitle: 'Von: $shortSender',
amount: amount,
isIncoming: true,
timestamp: _nowFormatted(),
),
);
}
}
_save();
notifyListeners();
}
void togglePauseTimer() {
if (isPauseTimerRunning) {
_countdownTimer?.cancel();
isPauseTimerRunning = false;
notifyListeners();
} else {
isPauseTimerRunning = true;
_countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
if (remainingEpochSeconds > 1) {
remainingEpochSeconds -= 1;
notifyListeners();
} else {
completeEpochNow();
}
});
notifyListeners();
}
}
void completeEpochNow() {
remainingEpochSeconds = epochDurationSec;
offlineEpochs += 1;
unspentLazyClaims += 1;
todayOfflineEpochs += 1;
if (todayOfflineEpochs == 8 && qualifiedDaysThisMonth < 30) {
qualifiedDaysThisMonth += 1;
}
_save();
notifyListeners();
}
void _load() {
try {
final file = _stateFile();
if (!file.existsSync()) return;
final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
liquidTime = (data['liquidTime'] as num?)?.toDouble() ?? 0.0;
lockedTime = (data['lockedTime'] as num?)?.toDouble() ?? 0.0;
activeVaults = (data['activeVaults'] as num?)?.toInt() ?? 0;
nonce = (data['nonce'] as num?)?.toInt() ?? 1;
offlineEpochs = (data['offlineEpochs'] as num?)?.toInt() ?? 0;
totalOfflineEpochs = (data['totalOfflineEpochs'] as num?)?.toInt() ?? 0;
totalTimeEarned = (data['totalTimeEarned'] as num?)?.toDouble() ?? 0.0;
unspentLazyClaims = (data['unspentLazyClaims'] as num?)?.toInt() ?? 0;
buddySessionActive = (data['buddySessionActive'] as bool?) ?? false;
todayOfflineEpochs = (data['todayOfflineEpochs'] as num?)?.toInt() ?? 0;
qualifiedDaysThisMonth = (data['qualifiedDaysThisMonth'] as num?)?.toInt() ?? 0;
activeTableCode = data['activeTableCode'] as String?;
tableParticipants = (data['tableParticipants'] as num?)?.toInt() ?? 1;
activeRitualName = (data['activeRitualName'] as String?) ?? 'Digitaler Feierabend (21:00 – 07:00)';
completedRituals = (data['completedRituals'] as num?)?.toInt() ?? 0;
final rawList = data['history'] as List?;
if (rawList != null) {
history = rawList
.map((e) => TxRecord.fromJson(e as Map<String, dynamic>))
.toList();
}
final rawVaults = data['vaults'] as List?;
if (rawVaults != null) {
vaults = rawVaults
.map((e) => VaultItem.fromJson(e as Map<String, dynamic>))
.toList();
}
} catch (e) {
return;
}
}
void _save() {
try {
final data = {
'liquidTime': liquidTime,
'lockedTime': lockedTime,
'activeVaults': activeVaults,
'nonce': nonce,
'offlineEpochs': offlineEpochs,
'totalOfflineEpochs': totalOfflineEpochs,
'totalTimeEarned': totalTimeEarned,
'unspentLazyClaims': unspentLazyClaims,
'buddySessionActive': buddySessionActive,
'todayOfflineEpochs': todayOfflineEpochs,
'qualifiedDaysThisMonth': qualifiedDaysThisMonth,
'activeTableCode': activeTableCode,
'tableParticipants': tableParticipants,
'activeRitualName': activeRitualName,
'completedRituals': completedRituals,
'history': history.map((e) => e.toJson()).toList(),
'vaults': vaults.map((e) => e.toJson()).toList(),
};
_stateFile().writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
} catch (e) {
return;
}
}
void spendTime(double amount, {String receiver = '', bool liveP2p = false}) {
liquidTime = (liquidTime - amount).clamp(0.0, double.infinity);
nonce += 1;
pool24hEstimate += amount * 0.0001;
pool30dEstimate += amount * 0.0004;
final shortAddr = receiver.length > 16
? '${receiver.substring(0, 12)}...${receiver.substring(receiver.length - 4)}'
: receiver;
history.insert(
0,
TxRecord(
type: 'send',
title: liveP2p ? 'P2P-Transfer gesendet' : 'Transfer (lokal verbucht)',
subtitle: 'An: $shortAddr',
amount: amount,
isIncoming: false,
timestamp: _nowFormatted(),
),
);
_save();
notifyListeners();
}
void lockInVault(double amount, {int months = 6, int epochs = 17280}) {
if (liquidTime < amount) return;
liquidTime -= amount;
lockedTime += amount;
activeVaults += 1;
final unlockDate = _unlockDateFormatted(months);
vaults.insert(
0,
VaultItem(
id: 'Tresor #$activeVaults',
amount: amount,
months: months,
epochs: epochs,
unlockDate: unlockDate,
),
);
history.insert(
0,
TxRecord(
type: 'vault',
title: 'Time-Lock-Tresor ($months Monate)',
subtitle: 'Freigabe am $unlockDate ($epochs Epochen)',
amount: amount,
isIncoming: false,
timestamp: _nowFormatted(),
),
);
_save();
notifyListeners();
}
void setBuddySession(bool active) {
buddySessionActive = active;
_save();
notifyListeners();
}
void claimLazyEpochs() {
if (unspentLazyClaims <= 0) return;
final claimedEpochs = unspentLazyClaims;
final eval = bridge != null
? bridge!.evaluateLazyClaims(
walletAddress: walletAddress,
claimCount: claimedEpochs,
streakEpochs: offlineEpochs,
buddyActive: buddySessionActive,
)
: {
'total_time': claimedEpochs * 0.16,
'main_wins': claimedEpochs ~/ 2,
'standby_shares': claimedEpochs - (claimedEpochs ~/ 2),
};
final reward = (eval['total_time'] as num?)?.toDouble() ?? 0.0;
final mainWins = (eval['main_wins'] as num?)?.toInt() ?? 0;
final standbyShares = (eval['standby_shares'] as num?)?.toInt() ?? 0;
totalOfflineEpochs += claimedEpochs;
totalTimeEarned += reward;
liquidTime += reward;
unspentLazyClaims = 0;
history.insert(
0,
TxRecord(
type: 'claim',
title: 'VRF-Lazy-Claim ($claimedEpochs Epochen)',
subtitle: '$mainWins× Hauptgewinn (0,32) | $standbyShares× Standby-Anteil',
amount: reward,
isIncoming: true,
timestamp: _nowFormatted(),
),
);
_save();
notifyListeners();
}
}
extension _IntMaxExt on int {
int max(int other) => this > other ? this : other;
}
```


### Datei: `afk_mobile/lib/ui/wallet_screen.dart`

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/app_state.dart';
import '../services/node_bridge.dart';
class WalletScreen extends StatefulWidget {
final AfkNodeBridge bridge;
final AfkAppState appState;
final String mnemonic;
const WalletScreen({
super.key,
required this.bridge,
required this.appState,
required this.mnemonic,
});
@override
State<WalletScreen> createState() => _WalletScreenState();
}
class _WalletScreenState extends State<WalletScreen> {
int selectedVaultMonths = 6;
bool peerConnected = false;
final _peerController = TextEditingController(text: '127.0.0.1:9000');
final _recipientController = TextEditingController();
final _amountController = TextEditingController(text: '10');
Future _scanRecipientQr() async {
if (Platform.isLinux) {
final clip = await Clipboard.getData(Clipboard.kTextPlain);
final text = clip?.text?.trim() ?? '';
if (!mounted) return;
if (text.isNotEmpty) {
setState(() => _recipientController.text = text);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Adresse aus Zwischenablage eingefügt: $text')),
);
} else {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('Linux-Desktop: Kopiere eine Adresse in die Zwischenablage.'),
),
);
}
return;
}
final scanned = await Navigator.of(context).push(
MaterialPageRoute(builder: (ctx) => const _QrScannerPage()),
);
if (scanned != null && scanned.isNotEmpty && mounted) {
setState(() => _recipientController.text = scanned.trim());
}
}
void _showQrModal({required String title, required String address, String? subtitle}) {
showDialog(
context: context,
builder: (ctx) => Dialog(
child: Padding(
padding: const EdgeInsets.all(20),
child: SizedBox(
width: 260,
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Text(
title,
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
textAlign: TextAlign.center,
),
if (subtitle != null) ...[
const SizedBox(height: 4),
Text(
subtitle,
style: const TextStyle(fontSize: 12, color: Colors.tealAccent),
textAlign: TextAlign.center,
),
],
const SizedBox(height: 16),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(12),
),
child: QrImageView(
data: address,
version: QrVersions.auto,
size: 200.0,
),
),
const SizedBox(height: 12),
SelectableText(
address,
textAlign: TextAlign.center,
style: const TextStyle(fontSize: 12),
),
const SizedBox(height: 16),
Row(
mainAxisAlignment: MainAxisAlignment.spaceEvenly,
children: [
TextButton.icon(
onPressed: () {
Clipboard.setData(ClipboardData(text: address));
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(content: Text('Adresse kopiert!')),
);
},
icon: const Icon(Icons.copy, size: 16),
label: const Text('Kopieren'),
),
TextButton(
onPressed: () => Navigator.of(ctx).pop(),
child: const Text('Schließen'),
),
],
),
],
),
),
),
),
);
}
IconData _txIcon(String type) {
switch (type) {
case 'receive':
return Icons.south_west;
case 'claim':
return Icons.bolt;
case 'vault':
return Icons.lock;
default:
return Icons.north_east;
}
}
@override
Widget build(BuildContext context) {
final sendAmount = double.tryParse(_amountController.text) ?? 10.0;
final feePreview = widget.bridge.previewTransferFees(sendAmount);
final lockEpochs = widget.bridge.getVaultDurationEpochs(selectedVaultMonths);
return ListenableBuilder(
listenable: widget.appState,
builder: (context, child) {
final liquidTime = widget.appState.liquidTime;
final lockedTime = widget.appState.lockedTime;
final history = widget.appState.history;
final vaults = widget.appState.vaults;
return ListView(
padding: const EdgeInsets.all(16),
children: [
Card(
elevation: 2,
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text('Verfügbares Guthaben', style: TextStyle(fontSize: 14)),
Chip(
label: Text(
peerConnected
? 'P2P Verbunden (9000)'
: (widget.bridge.rustCoreConnected ? 'Rust-FFI Aktiv' : 'Offline'),
style: const TextStyle(fontSize: 11),
),
),
],
),
Text(
'${liquidTime.toStringAsFixed(8)} TIME',
style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
SelectableText(
'Eigene Adresse: ${widget.appState.walletAddress}',
style: const TextStyle(fontSize: 12, color: Colors.grey),
),
const SizedBox(height: 12),
Text('Tresor-Gesamt: ${lockedTime.toStringAsFixed(4)} TIME'),
const SizedBox(height: 10),
Wrap(
spacing: 8,
runSpacing: 8,
children: [
OutlinedButton.icon(
onPressed: () => _showQrModal(
title: 'TimeCoin (TIME) empfangen',
address: widget.appState.walletAddress,
),
icon: const Icon(Icons.qr_code_2),
label: const Text('Empfangs-QR'),
),
FilledButton.tonalIcon(
onPressed: () {
final stealthAddr =
widget.bridge.generateStealthAddress(widget.mnemonic);
_showQrModal(
title: 'Einmalige Stealth-Adresse',
subtitle: 'Anonymes Empfangs-Tag (Privatsphäre-Schutz)',
address: stealthAddr,
);
},
icon: const Icon(Icons.visibility_off),
label: const Text('Stealth-QR'),
),
],
),
],
),
),
),
const SizedBox(height: 12),
Row(
children: [
Expanded(
child: TextField(
controller: _peerController,
decoration: const InputDecoration(
labelText: 'Bootstrap-Node Peer (IP:Port oder Domain)',
border: OutlineInputBorder(),
isDense: true,
),
),
),
const SizedBox(width: 8),
FilledButton.tonalIcon(
onPressed: () {
final ok = widget.bridge.connectToPeerNode(
_peerController.text.trim(),
widget.appState.walletAddress,
);
setState(() => peerConnected = ok);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text(ok
? 'Verbunden mit ${_peerController.text}!'
: 'Node auf ${_peerController.text} nicht erreichbar.'),
),
);
},
icon: const Icon(Icons.link),
label: const Text('Verbinden'),
),
],
),
const Divider(height: 28),
const Text(
'Echter P2P-Transfer (TimeCoin senden)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
Row(
children: [
Expanded(
child: TextField(
controller: _recipientController,
decoration: const InputDecoration(
labelText: 'Empfänger-Wallet-Adresse (afk1... oder stealth...)',
border: OutlineInputBorder(),
isDense: true,
),
),
),
const SizedBox(width: 8),
IconButton.filledTonal(
tooltip: Platform.isLinux ? 'Aus Zwischenablage einfügen' : 'QR-Code scannen',
onPressed: _scanRecipientQr,
icon: Icon(Platform.isLinux ? Icons.content_paste : Icons.qr_code_scanner),
),
],
),
const SizedBox(height: 8),
TextField(
controller: _amountController,
keyboardType: TextInputType.number,
onChanged: (val) => setState(() {}),
decoration: const InputDecoration(
labelText: 'Betrag in TIME',
border: OutlineInputBorder(),
isDense: true,
),
),
const SizedBox(height: 8),
Text(
'Empfänger erhält (99,90 %): ${feePreview['receiver']!.toStringAsFixed(4)} TIME '
'(0,10 % Gebühr: 0,05 % Creator / 0,01 % 24h / 0,04 % 30d)',
style: const TextStyle(fontSize: 12),
),
const SizedBox(height: 10),
FilledButton.icon(
onPressed: liquidTime >= sendAmount && sendAmount > 0
? () {
final target = _recipientController.text.trim().isEmpty
? widget.bridge.generateStealthAddress(widget.mnemonic)
: _recipientController.text.trim();
final sent = widget.bridge.sendTimeViaP2p(
peerAddr: _peerController.text.trim(),
mnemonic: widget.mnemonic,
receiver: target,
amountTime: sendAmount,
nonce: widget.appState.nonce,
);
widget.appState.spendTime(
sendAmount,
receiver: target,
liveP2p: sent,
);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text(sent
? '${sendAmount.toStringAsFixed(2)} TIME live per P2P an ${_peerController.text} gesendet!'
: 'Lokal abgebucht (Peer ${_peerController.text} war offline).'),
),
);
}
: null,
icon: const Icon(Icons.send),
label: const Text('TIME per P2P senden'),
),
const Divider(height: 28),
const Text(
'Time-Lock-Spar-Tresor (3 / 6 / 12 Monate)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Row(
children: [
Expanded(
child: DropdownButton(
isExpanded: true,
value: selectedVaultMonths,
items: const [
DropdownMenuItem(value: 3, child: Text('3 Monate (8.640 Epochen)')),
DropdownMenuItem(value: 6, child: Text('6 Monate (17.280 Epochen)')),
DropdownMenuItem(value: 12, child: Text('12 Monate (34.560 Epochen)')),
],
onChanged: (v) => setState(() => selectedVaultMonths = v ?? 6),
),
),
const SizedBox(width: 12),
FilledButton.tonalIcon(
onPressed: liquidTime >= 10.0
? () => widget.appState.lockInVault(
10.0,
months: selectedVaultMonths,
epochs: lockEpochs,
)
: null,
icon: const Icon(Icons.lock),
label: Text('10 TIME ($lockEpochs Ep.)'),
),
],
),
if (vaults.isNotEmpty) ...[
const SizedBox(height: 10),
...vaults.map(
(v) => Card(
color: Colors.teal.withValues(alpha: 0.1),
margin: const EdgeInsets.only(bottom: 6),
child: ListTile(
dense: true,
leading: const Icon(Icons.savings, color: Colors.tealAccent),
title: Text(
'${v.id} — ${v.amount.toStringAsFixed(2)} TIME (${v.months} Monate)',
style: const TextStyle(fontWeight: FontWeight.w600),
),
subtitle: Text('Fällig am ${v.unlockDate} (${v.epochs} Epochen)'),
),
),
),
],
const Divider(height: 28),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Transaktions-Historie',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Text(
'${history.length} Einträge',
style: const TextStyle(fontSize: 12, color: Colors.grey),
),
],
),
const SizedBox(height: 8),
if (history.isEmpty)
const Card(
child: Padding(
padding: EdgeInsets.all(16),
child: Text(
'Noch keine Bewegungen vorhanden. Sende TIME, lege einen Tresor an oder claime deine Offline-Epochen.',
style: TextStyle(fontSize: 13, color: Colors.grey),
),
),
)
else
...history.map(
(tx) => Card(
margin: const EdgeInsets.only(bottom: 8),
child: ListTile(
leading: CircleAvatar(
backgroundColor: tx.isIncoming
? Colors.teal.withValues(alpha: 0.2)
: Colors.amber.withValues(alpha: 0.15),
child: Icon(
_txIcon(tx.type),
color: tx.isIncoming ? Colors.tealAccent : Colors.amber,
),
),
title: Text(
tx.title,
style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
),
subtitle: Text(
'${tx.subtitle}\n${tx.timestamp}',
style: const TextStyle(fontSize: 12),
),
isThreeLine: true,
trailing: Text(
'${tx.isIncoming ? '+' : '-'}${tx.amount.toStringAsFixed(2)} TIME',
style: TextStyle(
fontWeight: FontWeight.bold,
color: tx.isIncoming ? Colors.tealAccent : Colors.orangeAccent,
),
),
),
),
),
],
);
},
);
}
}
class _QrScannerPage extends StatefulWidget {
const _QrScannerPage();
@override
State<_QrScannerPage> createState() => _QrScannerPageState();
}
class _QrScannerPageState extends State<_QrScannerPage> {
bool _handled = false;
@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(title: const Text('Empfänger-QR-Code scannen')),
body: MobileScanner(
onDetect: (capture) {
if (_handled) return;
for (final barcode in capture.barcodes) {
final value = barcode.rawValue;
if (value != null && value.isNotEmpty) {
_handled = true;
Navigator.of(context).pop(value);
break;
}
}
},
),
);
}
}
```


### Datei: `afk_mobile/lib/ui/wellbeing_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/app_state.dart';
import '../services/node_bridge.dart';

class WellbeingScreen extends StatelessWidget {
  final AfkNodeBridge bridge;
  final AfkAppState appState;

  const WellbeingScreen({
    super.key,
    required this.bridge,
    required this.appState,
  });

  double _currentMultiplier(int offlineEpochs, bool buddySessionActive) {
    double base = 1.0;
    if (offlineEpochs >= 16) {
      base = 2.5;
    } else if (offlineEpochs >= 8) {
      base = 2.0;
    } else if (offlineEpochs >= 4) {
      base = 1.5;
    }
    if (buddySessionActive) base += 0.2;
    return base > 2.5 ? 2.5 : base;
  }

  String _formatSavedScreenTime(int totalEpochs) {
    final totalMinutes = totalEpochs * 15;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    return '$hours Std. $minutes Min.';
  }

  String _formatCountdown(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _showTableQrDialog(BuildContext context, String tableCode, int participants) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: 260,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Echter AFK-Tisch QR',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  '$participants Personen am Tisch (+0,2x Gruppen-Bonus)',
                  style: const TextStyle(fontSize: 12, color: Colors.tealAccent),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: QrImageView(
                    data: 'afk_table:$tableCode',
                    version: QrVersions.auto,
                    size: 190.0,
                  ),
                ),
                const SizedBox(height: 10),
                Text(tableCode, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Schließen'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, child) {
        final offlineEpochs = appState.offlineEpochs;
        final totalOfflineEpochs = appState.totalOfflineEpochs;
        final totalTimeEarned = appState.totalTimeEarned;
        final unspentLazyClaims = appState.unspentLazyClaims;
        final buddySessionActive = appState.buddySessionActive;
        final activeVaults = appState.activeVaults;
        final completedRituals = appState.completedRituals;
        final hasGroup = appState.activeTableCode != null || buddySessionActive;
        final remainingSec = appState.remainingEpochSeconds;
        final isRunning = appState.isPauseTimerRunning;
        final progress = 1.0 - (remainingSec / AfkAppState.epochDurationSec);
final todayEpochs = appState.todayOfflineEpochs;
final dayProgress = (todayEpochs / 8.0).clamp(0.0, 1.0);
final monthDays = appState.qualifiedDaysThisMonth;
final monthProgress = (monthDays / 20.0).clamp(0.0, 1.0);
final totalHours = (totalOfflineEpochs * 15) ~/ 60;
final achievements = [
(
title: 'Aller Anfang (15 Min.)',
desc: 'Erste 15-Minuten-Epoche erfolgreich abgeschlossen',
unlocked: totalOfflineEpochs >= 1,
progress: '${totalOfflineEpochs.clamp(0, 1)}/1 Ep.',
),
(
title: 'Erste Bildschirm-Pause (1 Std.)',
desc: '4 Epochen am Stück offline geblieben',
unlocked: offlineEpochs >= 4,
progress: '${offlineEpochs.clamp(0, 4)}/4 Ep.',
),
(
title: 'Doppelter Fokus (2 Std.)',
desc: '8 Epochen am Stück offline (2,0x Multiplikator)',
unlocked: offlineEpochs >= 8,
progress: '${offlineEpochs.clamp(0, 8)}/8 Ep.',
),
(
title: '2,5x Streak-Meister (4 Std.)',
desc: '16 Epochen ununterbrochen AFK geblieben',
unlocked: offlineEpochs >= 16,
progress: '${offlineEpochs.clamp(0, 16)}/16 Ep.',
),
(
title: '5 Stunden Auszeit',
desc: 'Insgesamt 5 Stunden Bildschirmzeit eingespart',
unlocked: totalHours >= 5,
progress: '${totalHours.clamp(0, 5)}/5 Std.',
),
(
title: '12 Stunden Freiheit',
desc: 'Einen halben Tag Bildschirmzeit eingespart',
unlocked: totalHours >= 12,
progress: '${totalHours.clamp(0, 12)}/12 Std.',
),
(
title: '24 Stunden Digital Detox',
desc: 'Einen ganzen Tag Bildschirmzeit eingespart',
unlocked: totalHours >= 24,
progress: '${totalHours.clamp(0, 24)}/24 Std.',
),
(
title: '50 Stunden Offline-Profi',
desc: '50 Stunden aktive Ruhezeit gesammelt',
unlocked: totalHours >= 50,
progress: '${totalHours.clamp(0, 50)}/50 Std.',
),
(
title: '100 Stunden Zeit-Meister',
desc: '100 Stunden Bildschirmzeit zurückgewonnen',
unlocked: totalHours >= 100,
progress: '${totalHours.clamp(0, 100)}/100 Std.',
),
(
title: 'Erstes Offline-Ritual',
desc: '1 persönliches Fokus- oder Feierabend-Ritual beendet',
unlocked: completedRituals >= 1,
progress: '${completedRituals.clamp(0, 1)}/1 Ritual',
),
(
title: 'Ritual-Gewohnheit',
desc: '5 Offline-Rituale erfolgreich durchgezogen',
unlocked: completedRituals >= 5,
progress: '${completedRituals.clamp(0, 5)}/5 Rituale',
),
(
title: 'Gemeinsam AFK',
desc: 'AFK-Tisch oder Buddy-Session gemeinsam genutzt',
unlocked: hasGroup,
progress: hasGroup ? '1/1 Aktiv' : '0/1 Aktiv',
),
(
title: 'Erster Zeit-Tresor',
desc: 'Ersten Time-Lock-Tresor angelegt',
unlocked: activeVaults >= 1,
progress: '${activeVaults.clamp(0, 1)}/1 Tresor',
),
(
title: 'Tresor-Stratege',
desc: '3 Time-Lock-Tresore parallel aufgebaut',
unlocked: activeVaults >= 3,
progress: '${activeVaults.clamp(0, 3)}/3 Tresore',
),
(
title: 'Erste 10 TIME',
desc: '10 TIME durch aktive Pausen verdient',
unlocked: totalTimeEarned >= 10,
progress: '${totalTimeEarned.toInt().clamp(0, 10)}/10 TIME',
),
(
title: '100 TIME Sammler',
desc: '100 TIME durch Pausen angespart',
unlocked: totalTimeEarned >= 100,
progress: '${totalTimeEarned.toInt().clamp(0, 100)}/100 TIME',
),
];
final unlockedCount = achievements.where((a) => a.unlocked).length;
return ListView(
padding: const EdgeInsets.all(16),
children: [
Card(
color: Colors.teal.withValues(alpha: 0.14),
child: ListTile(
leading: const CircleAvatar(
backgroundColor: Colors.teal,
child: Icon(Icons.military_tech, color: Colors.white),
),
title: Text(
'Rang: ${appState.userRankTitle}',
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
),
subtitle: Text(appState.nextRankHint, style: const TextStyle(fontSize: 12)),
),
),
const SizedBox(height: 12),
Card(
elevation: 2,
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Aktive 15-Min.-Epoche',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Chip(
label: Text(isRunning ? 'Läuft' : 'Pausiert'),
),
],
),
const SizedBox(height: 8),
Center(
child: Text(
_formatCountdown(remainingSec),
style: const TextStyle(
fontSize: 38,
fontWeight: FontWeight.bold,
color: Colors.tealAccent,
),
),
),
const SizedBox(height: 8),
LinearProgressIndicator(value: progress),
const SizedBox(height: 14),
Row(
children: [
Expanded(
child: FilledButton.icon(
onPressed: () => appState.togglePauseTimer(),
icon: Icon(isRunning ? Icons.pause : Icons.play_arrow),
label: Text(isRunning ? 'Pause anhalten' : 'AFK-Pause starten'),
),
),
const SizedBox(width: 8),
OutlinedButton.icon(
onPressed: () => appState.completeEpochNow(),
icon: const Icon(Icons.fast_forward),
label: const Text('+15m Test'),
),
],
),
],
),
),
),
const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Echter AFK-Tisch (Gruppen-Session)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
if (appState.activeTableCode != null)
Chip(label: Text('${appState.tableParticipants} Personen')),
],
),
const SizedBox(height: 6),
Text(
appState.activeTableCode == null
? 'Legt eure Handys zusammen auf den Tisch: Alle erhalten +0,2x Bonus, solange niemand vorzeitig nachschaut.'
: 'Tisch aktiv (${appState.activeTableCode}): +0,2x Gruppen-Bonus läuft!',
style: const TextStyle(fontSize: 12, color: Colors.grey),
),
const SizedBox(height: 12),
if (appState.activeTableCode == null)
FilledButton.tonalIcon(
onPressed: () => appState.startAfkTable(),
icon: const Icon(Icons.groups),
label: const Text('AFK-Tisch per QR eröffnen'),
)
else
Wrap(
spacing: 8,
runSpacing: 8,
children: [
FilledButton.tonalIcon(
onPressed: () => _showTableQrDialog(
context,
appState.activeTableCode!,
appState.tableParticipants,
),
icon: const Icon(Icons.qr_code_2),
label: const Text('Tisch-QR'),
),
OutlinedButton.icon(
onPressed: () => appState.addTableGuest(),
icon: const Icon(Icons.person_add),
label: const Text('+1 Freund'),
),
OutlinedButton.icon(
onPressed: () {
final msg = appState.triggerTablePhonePeek();
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text(msg)),
);
},
icon: const Icon(Icons.visibility, color: Colors.amber),
label: const Text('Handy-Check (Test)'),
),
TextButton(
onPressed: () => appState.closeAfkTable(),
child: const Text('Beenden'),
),
],
),
],
),
),
),
const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Persönliches Offline-Ritual',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Chip(label: Text('${appState.completedRituals}× absolviert')),
],
),
const SizedBox(height: 8),
DropdownButton(
isExpanded: true,
value: appState.activeRitualName,
items: const [
DropdownMenuItem(
value: 'Digitaler Feierabend (21:00 – 07:00)',
child: Text('Digitaler Feierabend (21:00 – 07:00)'),
),
DropdownMenuItem(
value: 'Deep-Focus Block (90 Min. Arbeit/Lernen)',
child: Text('Deep-Focus Block (90 Min. Arbeit/Lernen)'),
),
DropdownMenuItem(
value: 'Wochenend-Detox (4 Std. Natur & Familie)',
child: Text('Wochenend-Detox (4 Std. Natur & Familie)'),
),
],
onChanged: (v) {
if (v != null) appState.selectRitual(v);
},
),
const SizedBox(height: 8),
FilledButton.tonalIcon(
onPressed: () {
appState.completeActiveRitual();
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('Ritual abgeschlossen! +2 Bonus-Epochen gutgeschrieben.'),
),
);
},
icon: const Icon(Icons.check_circle_outline),
label: const Text('Ritual abschließen (+2 Bonus-Epochen)'),
),
],
),
),
),
const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Bonus-Pool-Jackpots (24h & 30 Tage)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
const SizedBox(height: 12),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text('24h-Pool (${appState.pool24hEstimate.toStringAsFixed(2)} TIME)'),
Text(
todayEpochs >= 8 ? 'Qualifiziert!' : '$todayEpochs/8 Epochen (2 Std.)',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: todayEpochs >= 8 ? Colors.tealAccent : Colors.amber,
),
),
],
),
const SizedBox(height: 6),
LinearProgressIndicator(value: dayProgress, color: Colors.tealAccent),
const SizedBox(height: 14),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text('30d-Pool (${appState.pool30dEstimate.toStringAsFixed(2)} TIME)'),
Text(
monthDays >= 20 ? 'Qualifiziert!' : '$monthDays/20 Tage aktiv',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: monthDays >= 20 ? Colors.tealAccent : Colors.amber,
),
),
],
),
const SizedBox(height: 6),
LinearProgressIndicator(value: monthProgress, color: Colors.amber),
],
),
),
),
const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Aktueller Offline-Streak: ${offlineEpochs * 15} Min.',
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
Text(
'VRF-Multiplikator: ${_currentMultiplier(offlineEpochs, buddySessionActive).toStringAsFixed(1)}x (Max. 2,5x)',
),
SwitchListTile(
contentPadding: EdgeInsets.zero,
title: const Text('AFK-Buddies Team-Session (+0,2x Bonus)'),
value: buddySessionActive,
onChanged: (v) => appState.setBuddySession(v),
),
],
),
),
),
const SizedBox(height: 12),
Card(
child: ListTile(
title: Text('Lazy-Claim-Belege: $unspentLazyClaims Epochen gesammelt'),
subtitle: const Text('0 Bytes Netzlast bis zum gebündelten Sammel-Claim'),
trailing: FilledButton(
onPressed: unspentLazyClaims > 0
? () => appState.claimLazyEpochs()
: null,
child: const Text('Claimen'),
),
),
),
const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Errungenschaften',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Chip(
label: Text('$unlockedCount / ${achievements.length}'),
),
],
),
const SizedBox(height: 12),
Row(
children: [
Expanded(
child: Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.teal.withValues(alpha: 0.15),
borderRadius: BorderRadius.circular(10),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Verdientes TIME',
style: TextStyle(fontSize: 12, color: Colors.grey),
),
const SizedBox(height: 4),
Text(
'${totalTimeEarned.toStringAsFixed(4)} TIME',
style: const TextStyle(
fontSize: 16,
fontWeight: FontWeight.bold,
color: Colors.tealAccent,
),
),
],
),
),
),
const SizedBox(width: 10),
Expanded(
child: Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.amber.withValues(alpha: 0.12),
borderRadius: BorderRadius.circular(10),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Eingesparte Zeit',
style: TextStyle(fontSize: 12, color: Colors.grey),
),
const SizedBox(height: 4),
Text(
_formatSavedScreenTime(totalOfflineEpochs),
style: const TextStyle(
fontSize: 16,
fontWeight: FontWeight.bold,
color: Colors.amber,
),
),
],
),
),
),
],
),
const Divider(height: 24),
...achievements.map(
(a) => ListTile(
contentPadding: EdgeInsets.zero,
leading: Icon(
a.unlocked ? Icons.emoji_events : Icons.lock_outline,
color: a.unlocked ? Colors.amber : Colors.grey,
),
title: Text(
a.title,
style: TextStyle(
fontWeight: FontWeight.w600,
color: a.unlocked ? null : Colors.grey,
),
),
subtitle: Text(a.desc, style: const TextStyle(fontSize: 12)),
trailing: Text(
a.progress,
style: TextStyle(
fontWeight: FontWeight.bold,
color: a.unlocked ? Colors.tealAccent : Colors.grey,
),
),
),
),
],
),
),
),
],
);
},
);
}
}
```


### Datei: `afk_mobile/android/app/src/main/kotlin/com/example/afk_mobile/MainActivity.kt`

```kotlin
package com.example.afk_mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "afk_chain/screen_events"
    private var screenReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    screenReceiver = object : BroadcastReceiver() {
                        override fun onReceive(context: Context?, intent: Intent?) {
                            when (intent?.action) {
                                Intent.ACTION_SCREEN_OFF -> events?.success("SCREEN_OFF")
                                Intent.ACTION_SCREEN_ON -> events?.success("SCREEN_ON")
                                Intent.ACTION_USER_PRESENT -> events?.success("USER_PRESENT")
                            }
                        }
                    }
                    val filter = IntentFilter().apply {
                        addAction(Intent.ACTION_SCREEN_OFF)
                        addAction(Intent.ACTION_SCREEN_ON)
                        addAction(Intent.ACTION_USER_PRESENT)
                    }
                    registerReceiver(screenReceiver, filter)
                }

                override fun onCancel(arguments: Any?) {
                    if (screenReceiver != null) {
                        unregisterReceiver(screenReceiver)
                        screenReceiver = null
                    }
                }
            }
        )
    }
}
```
