#![allow(dead_code)]

pub mod achievements;
pub mod block;
pub mod consensus;
pub mod network;
pub mod rewards;
pub mod storage;
pub mod transaction;
pub mod wallet;

use rewards::MICRO_UNIT;
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use wallet::{AfkWallet, EncryptedWalletBackup, LockDurationMonths};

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
    tx.calculate_split(current_epoch, rewards::TOTAL_MINTING_EPOCHS)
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

    let wire = network::P2pWireMessage::NewTransaction {
        tx,
        is_fluff: true,
    };
    network::P2pNetwork::send_to_addr(peer_addr, &wire)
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
