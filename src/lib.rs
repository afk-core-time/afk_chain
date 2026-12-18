#![allow(dead_code)]

pub mod achievements;
pub mod block;
pub mod consensus;
pub mod miner;
pub mod network;
pub mod rewards;
pub mod social;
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
use std::sync::atomic::Ordering;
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
            P2pWireMessage::MinedMicroBlock { block } => {
                if miner::verify_micro_block(&block, false) {
                    let rt = get_miner_runtime();
                    if let Ok(mut st) = rt.state.lock() {
                        if block.epoch_slot >= st.last_mined_slot && block.height > st.current_height {
                            st.current_height = block.height;
                            st.last_mined_slot = block.epoch_slot;
                            st.last_block_hash = block.block_hash.clone();
                            st.current_reward_micro = miner::calculate_node_block_reward_micro(block.height);
                        }
                    }
                    let wire = P2pWireMessage::MinedMicroBlock { block: block.clone() };
                for target in ["127.0.0.1:9000", "127.0.0.1:9005"] {
                    let _ = P2pNetwork::send_to_addr(target, &wire);
                }
                if let Ok(mut list) = rt.mined_blocks.lock() {
                        if !list.iter().any(|b| b.block_hash == block.block_hash) {
                            list.insert(0, block.clone());
                            if list.len() > 25 {
                                list.truncate(25);
                            }
                        }
                    }
                    events.push(serde_json::json!({
                        "kind": "pow_peer_block",
                        "sender": block.miner_address,
                        "amount_time": 0.0,
                        "epoch": block.height
                    }));
                }
            }
            P2pWireMessage::Hello { .. } | P2pWireMessage::LazyClaim { .. } | P2pWireMessage::PunchRequest { .. } | P2pWireMessage::PunchOffer { .. } => {}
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
        stealth_output: None,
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
stealth_output: None,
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

// --- v0.3.0: P2P Lazy-Claim Broadcast & Dual-Key Stealth Scanner ---

#[no_mangle]
pub extern "C" fn afk_broadcast_lazy_claim_ffi(
    peer_addr_ptr: *const c_char,
    mnemonic_ptr: *const c_char,
    epoch: u64,
    offline_epochs: u64,
    vrf_hash_ptr: *const c_char,
    reward_micro: u64,
) -> bool {
    if peer_addr_ptr.is_null() || mnemonic_ptr.is_null() || vrf_hash_ptr.is_null() {
        return false;
    }
    let peer_addr = unsafe { CStr::from_ptr(peer_addr_ptr) }.to_str().unwrap_or("");
    let phrase = unsafe { CStr::from_ptr(mnemonic_ptr) }.to_str().unwrap_or("");
    let vrf_hash = unsafe { CStr::from_ptr(vrf_hash_ptr) }.to_str().unwrap_or("");

    let Ok(wallet) = AfkWallet::from_mnemonic(phrase) else {
        return false;
    };

    let payload = format!(
        "AFK_CLAIM_V1:{}:{}:{}:{}:{}",
        wallet.public_address, epoch, offline_epochs, vrf_hash, reward_micro
    );
    let Ok(signature) = wallet.sign_bytes(payload.as_bytes()) else {
        return false;
    };

    let claim = network::LazyClaimProof {
        wallet_address: wallet.public_address,
        pubkey_hex: wallet.public_key_hex,
        epoch,
        offline_epochs,
        vrf_hash: vrf_hash.to_string(),
        reward_micro,
        signature,
    };

    let wire = P2pWireMessage::LazyClaim { claim };
    if peer_addr.is_empty() || peer_addr == "auto" {
        for seed in P2pNetwork::resolve_dns_seeds() {
            if P2pNetwork::send_to_addr(&seed, &wire) {
                return true;
            }
        }
        false
    } else {
        P2pNetwork::send_to_addr(peer_addr, &wire)
    }
}

#[no_mangle]
pub extern "C" fn afk_poll_incoming_stealth_ffi(
    wallet_addr_ptr: *const c_char,
    view_secret_ptr: *const c_char,
) -> *mut c_char {
    if wallet_addr_ptr.is_null() {
        return CString::new("[]").unwrap().into_raw();
    }
    let my_addr = unsafe { CStr::from_ptr(wallet_addr_ptr) }.to_str().unwrap_or("");
    let view_sec = if view_secret_ptr.is_null() {
        ""
    } else {
        unsafe { CStr::from_ptr(view_secret_ptr) }.to_str().unwrap_or("")
    };

    let scanner_wallet = AfkWallet {
        mnemonic: None,
        spend_secret: String::new(),
        view_secret: view_sec.to_string(),
        public_key_hex: String::new(),
        public_address: my_addr.to_string(),
        liquid_balance_micro: 0,
        vaults: Vec::new(),
    };

    let messages: Vec<P2pWireMessage> = {
        if let Ok(mut queue) = get_mobile_inbox().lock() {
            queue.drain(..).collect()
        } else {
            Vec::new()
        }
    };

    let mut events = Vec::new();
    for msg in messages {
        if let P2pWireMessage::NewTransaction { tx, .. } = msg {
            let is_direct = tx.receiver == my_addr;
            let is_stealth = !view_sec.is_empty()
                && tx
                    .stealth_output
                    .as_ref()
                    .map(|out| scanner_wallet.owns_stealth_output(out))
                    .unwrap_or(false);

            if (is_direct || is_stealth) && tx.verify_signature() {
                let split = tx.calculate_split(1, TOTAL_MINTING_EPOCHS);
                let amount_time = (split.receiver_amount as f64) / (MICRO_UNIT as f64);
                events.push(serde_json::json!({
                    "kind": if is_stealth { "stealth_tx" } else { "tx" },
                    "sender": tx.sender,
                    "receiver": tx.receiver,
                    "amount_time": amount_time,
                    "epoch": 0
                }));
            }
        }
    }

    CString::new(serde_json::Value::Array(events).to_string())
        .unwrap()
        .into_raw()
}

// --- v0.4.0: AFK-Einsatz-Tisch & Wöchentliche Freundes-Liga FFI ---

#[no_mangle]
pub extern "C" fn afk_create_stake_table_ffi(
    host_addr_ptr: *const c_char,
    stake_micro: u64,
    duration_epochs: u64,
) -> *mut c_char {
    let host = if host_addr_ptr.is_null() {
        "afk1_host"
    } else {
        unsafe { CStr::from_ptr(host_addr_ptr) }.to_str().unwrap_or("afk1_host")
    };
    let now_ts = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    let session = social::StakeTableSession::new(host, stake_micro, duration_epochs, now_ts);
    let json = serde_json::to_string(&session).unwrap_or_else(|_| "{}".to_string());
    CString::new(json).unwrap().into_raw()
}

#[no_mangle]
pub extern "C" fn afk_sign_table_penalty_ffi(
    mnemonic_ptr: *const c_char,
    table_id_ptr: *const c_char,
    stake_micro: u64,
    beneficiaries_csv_ptr: *const c_char,
) -> *mut c_char {
    if mnemonic_ptr.is_null() || table_id_ptr.is_null() || beneficiaries_csv_ptr.is_null() {
        return CString::new("{}").unwrap().into_raw();
    }
    let phrase = unsafe { CStr::from_ptr(mnemonic_ptr) }.to_str().unwrap_or("");
    let table_id = unsafe { CStr::from_ptr(table_id_ptr) }.to_str().unwrap_or("");
    let csv = unsafe { CStr::from_ptr(beneficiaries_csv_ptr) }.to_str().unwrap_or("");

    let beneficiaries: Vec<String> = csv
        .split(',')
        .map(|s| s.trim().to_string())
        .filter(|s| !s.is_empty())
        .collect();

    let Ok(wallet) = AfkWallet::from_mnemonic(phrase) else {
        return CString::new("{}").unwrap().into_raw();
    };
    match social::sign_table_penalty(&wallet, table_id, stake_micro, &beneficiaries) {
        Ok(tx) => CString::new(serde_json::to_string(&tx).unwrap_or_else(|_| "{}".into()))
            .unwrap()
            .into_raw(),
        Err(_) => CString::new("{}").unwrap().into_raw(),
    }
}

#[no_mangle]
pub extern "C" fn afk_sign_weekly_score_ffi(
    mnemonic_ptr: *const c_char,
    week_id_ptr: *const c_char,
    nickname_ptr: *const c_char,
    offline_epochs: u64,
) -> *mut c_char {
    if mnemonic_ptr.is_null() || week_id_ptr.is_null() {
        return CString::new("{}").unwrap().into_raw();
    }
    let phrase = unsafe { CStr::from_ptr(mnemonic_ptr) }.to_str().unwrap_or("");
    let week_id = unsafe { CStr::from_ptr(week_id_ptr) }.to_str().unwrap_or("2026-W51");
    let nickname = if nickname_ptr.is_null() {
        "AFK-Pionier"
    } else {
        unsafe { CStr::from_ptr(nickname_ptr) }.to_str().unwrap_or("AFK-Pionier")
    };

    let Ok(wallet) = AfkWallet::from_mnemonic(phrase) else {
        return CString::new("{}").unwrap().into_raw();
    };
    match social::create_weekly_score_proof(&wallet, week_id, nickname, offline_epochs) {
        Ok(proof) => CString::new(serde_json::to_string(&proof).unwrap_or_else(|_| "{}".into()))
            .unwrap()
            .into_raw(),
        Err(_) => CString::new("{}").unwrap().into_raw(),
    }
}

#[no_mangle]
pub extern "C" fn afk_verify_weekly_score_ffi(proof_json_ptr: *const c_char) -> bool {
    if proof_json_ptr.is_null() {
        return false;
    }
    let raw = unsafe { CStr::from_ptr(proof_json_ptr) }.to_str().unwrap_or("");
    let Ok(proof) = serde_json::from_str::<social::WeeklyScoreProof>(raw) else {
        return false;
    };
    social::verify_weekly_score_proof(&proof)
}



// --- v0.5.0: Full-Node Micro-Block Mining FFI (15-Minuten-Epochen-Slot & 36M Supply-Cap) ---

static MINER_RUNTIME: OnceLock<Arc<miner::MinerRuntime>> = OnceLock::new();

fn get_miner_runtime() -> &'static Arc<miner::MinerRuntime> {
    MINER_RUNTIME.get_or_init(|| Arc::new(miner::MinerRuntime::new()))
}

#[no_mangle]
pub extern "C" fn afk_start_background_miner_ffi(
    miner_addr_ptr: *const c_char,
    difficulty_bits: u8,
) -> bool {
    let miner_addr = if miner_addr_ptr.is_null() {
        "afk1_node".to_string()
    } else {
        unsafe { CStr::from_ptr(miner_addr_ptr) }
            .to_str()
            .unwrap_or("afk1_node")
            .to_string()
    };

    let rt = Arc::clone(get_miner_runtime());
    let diff = difficulty_bits.clamp(8, 24);

    if let Ok(mut st) = rt.state.lock() {
        st.miner_address = miner_addr.clone();
        st.difficulty_bits = diff;
        st.current_reward_micro = miner::calculate_node_block_reward_micro(st.current_height);
        if st.last_block_hash.is_empty() {
            st.last_block_hash =
                "0000000000000000000000000000000000000000000000000000000000000000".to_string();
        }
    }

    if rt.running.swap(true, Ordering::SeqCst) {
        return true;
    }

    if let Ok(mut st) = rt.state.lock() {
        st.running = true;
    }

    std::thread::spawn(move || {
        while rt.running.load(Ordering::Relaxed) {
            let now_sec = SystemTime::now()
            .duration_since(UNIX_EPOCH)
.map(|d| d.as_secs())
.unwrap_or(0);
let slot_duration = miner::MAINNET_EPOCH_SEC;
let current_slot = now_sec / slot_duration;
let remaining_sec = slot_duration - (now_sec % slot_duration);
let (height, prev_hash, current_diff, last_slot) = {
let mut st = rt.state.lock().unwrap();
st.seconds_until_next_slot = remaining_sec;
st.current_reward_micro = miner::calculate_node_block_reward_micro(st.current_height);
(
st.current_height + 1,
st.last_block_hash.clone(),
st.difficulty_bits,
st.last_mined_slot,
)
};
// Strikt maximal 1 Micro-Block pro Epochen-Slot (verhindert Über-Emission!)
if current_slot <= last_slot {
std::thread::sleep(std::time::Duration::from_millis(500));
continue;
}
let inbox_count = get_mobile_inbox()
.lock()
.map(|v| v.len() as u64)
.unwrap_or(0);
let relayed = inbox_count.max(1);
let root = miner::compute_payload_root(&[format!(
"slot:{current_slot}:height:{height}:relayed:{relayed}:miner:{miner_addr}"
)]);
if let Some(block) = miner::mine_micro_block(
current_slot,
height,
&prev_hash,
&root,
&miner_addr,
current_diff,
relayed,
250_000,
Some(&rt.total_hashes),
) {
if let Ok(mut st) = rt.state.lock() {
st.blocks_mined += 1;
st.current_height = block.height;
st.last_mined_slot = block.epoch_slot;
st.total_earned_micro += block.reward_micro;
st.current_reward_micro = miner::calculate_node_block_reward_micro(block.height);
st.last_block_hash = block.block_hash.clone();
st.total_hashes = rt.total_hashes.load(Ordering::Relaxed);
}
if let Ok(mut list) = rt.mined_blocks.lock() {
list.insert(0, block);
if list.len() > 25 {
list.truncate(25);
}
}
} else {
if let Ok(mut st) = rt.state.lock() {
st.total_hashes = rt.total_hashes.load(Ordering::Relaxed);
}
std::thread::yield_now();
}
}
if let Ok(mut st) = rt.state.lock() {
st.running = false;
}
});
true
}
#[no_mangle]
pub extern "C" fn afk_stop_background_miner_ffi() -> bool {
let rt = get_miner_runtime();
rt.running.store(false, Ordering::SeqCst);
if let Ok(mut st) = rt.state.lock() {
st.running = false;
}
true
}
#[no_mangle]
pub extern "C" fn afk_get_miner_stats_ffi() -> *mut c_char {
let rt = get_miner_runtime();
let total_hashes = rt.total_hashes.load(Ordering::Relaxed);
let mut snapshot = rt
.state
.lock()
.map(|s| s.clone())
.unwrap_or_default();
snapshot.total_hashes = total_hashes;
snapshot.running = rt.running.load(Ordering::Relaxed);
let recent_blocks = rt
.mined_blocks
.lock()
.map(|b| b.clone())
.unwrap_or_default();
let payload = serde_json::json!({
"stats": snapshot,
"recent_blocks": recent_blocks
});
CString::new(payload.to_string()).unwrap().into_raw()
}


#[no_mangle]
pub extern "C" fn afk_get_creator_wallet_ffi() -> *mut c_char {
    CString::new(rewards::CREATOR_WALLET_ADDRESS).unwrap().into_raw()
}
