#![allow(dead_code)]

pub mod block;
pub mod consensus;
pub mod health_proof;
pub mod network;
pub mod rewards;
pub mod storage;
pub mod transaction;
pub mod wallet;

use rewards::MICRO_UNIT;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use wallet::{AfkWallet, LockDurationMonths};

/// Erzeugt eine neue AFK-Wallet und gibt ihre öffentliche Adresse als C-String zurück
#[no_mangle]
pub extern "C" fn afk_generate_wallet_address_ffi() -> *mut c_char {
    let w = AfkWallet::generate();
    CString::new(w.public_address).unwrap().into_raw()
}

/// Berechnet den 0,10 % Gebühren-Split in Mikro-TIME (gibt Empfänger-Betrag zurück)
#[no_mangle]
pub extern "C" fn afk_calc_receiver_micro_ffi(
    amount_micro: u64,
    current_epoch: u64,
    is_active_fullnode: bool,
) -> u64 {
    let tx = transaction::Transaction {
        sender: String::new(),
        receiver: String::new(),
        amount_micro,
        nonce: 1,
        is_active_fullnode,
        signature: String::new(),
    };
    tx.calculate_split(current_epoch, rewards::TOTAL_MINTING_EPOCHS)
        .receiver_amount
}

/// Prüft die Time-Lock-Tresor-Laufzeit in Epochen (3, 6 oder 12 Monate)
#[no_mangle]
pub extern "C" fn afk_vault_epochs_ffi(months: u8) -> u64 {
    match months {
        3 => LockDurationMonths::Three.to_epochs(),
        6 => LockDurationMonths::Six.to_epochs(),
        12 => LockDurationMonths::Twelve.to_epochs(),
        _ => 0,
    }
}

/// Gibt den C-String aus Rust sauber wieder frei
#[no_mangle]
pub extern "C" fn afk_free_string_ffi(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe {
            let _ = CString::from_raw(ptr);
        }
    }
}

/// Prüft, ob ein Stealth-Tag gültig formatiert ist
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

/// Sendet eine echte P2P-Transaktion an einen laufenden AFK-Peer (z. B. "127.0.0.1:9000")
#[no_mangle]
pub extern "C" fn afk_p2p_send_tx_ffi(
    peer_addr_ptr: *const c_char,
    sender_ptr: *const c_char,
    receiver_ptr: *const c_char,
    amount_micro: u64,
    nonce: u64,
) -> bool {
    if peer_addr_ptr.is_null() || sender_ptr.is_null() || receiver_ptr.is_null() {
        return false;
    }
    let peer_addr = unsafe { CStr::from_ptr(peer_addr_ptr) }.to_str().unwrap_or("");
    let sender = unsafe { CStr::from_ptr(sender_ptr) }.to_str().unwrap_or("");
    let receiver = unsafe { CStr::from_ptr(receiver_ptr) }.to_str().unwrap_or("");

    let tx = transaction::Transaction {
        sender: sender.to_string(),
        receiver: receiver.to_string(),
        amount_micro,
        nonce,
        is_active_fullnode: true,
        signature: format!("ffi_sig_{}_{}", nonce, amount_micro),
    };

    let wire = network::P2pWireMessage::NewTransaction {
        tx,
        is_fluff: true,
    };
    network::P2pNetwork::send_to_addr(peer_addr, &wire)
}

/// Meldet die Flutter-App per P2P-Hello bei einer laufenden Desktop-Node an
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

    let hello = network::P2pWireMessage::Hello {
        peer: network::PeerInfo {
            peer_id: format!("FlutterUI_{}", &wallet_addr[..wallet_addr.len().min(10)]),
            multiaddr: "127.0.0.1:9005".into(),
            role: network::NodeRole::Smartphone,
            protocol_version: 1,
        },
        current_epoch: 0,
    };
    network::P2pNetwork::send_to_addr(peer_addr, &hello)
}
