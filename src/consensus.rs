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
