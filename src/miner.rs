use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::Mutex;
use std::time::{SystemTime, UNIX_EPOCH};

pub const MAX_TOTAL_SUPPLY_MICRO: u64 = 36_000_000 * 1_000_000;
pub const MAX_NODE_POOL_20Y_MICRO: u64 = 5_400_000 * 1_000_000; // Max. 15% der 36 Mio. TIME über 20 Jahre
pub const TOTAL_20Y_EPOCHS: u64 = 701_280;                      // 20 Jahre à 365.25 Tage à 96 Epochen
pub const HALVING_INTERVAL_EPOCHS: u64 = 140_256;               // Alle 4 Jahre (701.280 / 5)
pub const INITIAL_NODE_REWARD_MICRO: u64 = 2_000_000;           // 2.0 TIME pro 15-Minuten-Epoche in Jahren 1–4
pub const MAINNET_EPOCH_SEC: u64 = 900;                         // 15 Minuten pro Block-Slot
pub const DEFAULT_DIFFICULTY_BITS: u8 = 18;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct MicroBlock {
    pub epoch_slot: u64,
    pub height: u64,
    pub prev_hash: String,
    pub payload_root: String,
    pub miner_address: String,
    pub timestamp: u64,
    pub difficulty_bits: u8,
    pub nonce: u64,
    pub relayed_items: u64,
    pub reward_micro: u64,
    pub block_hash: String,
}

#[derive(Debug, Clone, Serialize, Deserialize, Default)]
pub struct MinerStats {
    pub running: bool,
    pub fast_test_mode: bool,
    pub miner_address: String,
    pub blocks_mined: u64,
    pub total_hashes: u64,
    pub total_earned_micro: u64,
    pub current_height: u64,
    pub current_reward_micro: u64,
    pub difficulty_bits: u8,
    pub last_block_hash: String,
    pub last_mined_slot: u64,
    pub seconds_until_next_slot: u64,
}

pub struct MinerRuntime {
    pub running: AtomicBool,
    pub fast_test_mode: AtomicBool,
    pub total_hashes: AtomicU64,
    pub state: Mutex<MinerStats>,
    pub mined_blocks: Mutex<Vec<MicroBlock>>,
}

impl MinerRuntime {
    pub fn new() -> Self {
        Self {
            running: AtomicBool::new(false),
            fast_test_mode: AtomicBool::new(false),
            total_hashes: AtomicU64::new(0),
            state: Mutex::new(MinerStats {
                difficulty_bits: DEFAULT_DIFFICULTY_BITS,
                current_reward_micro: INITIAL_NODE_REWARD_MICRO,
                ..Default::default()
            }),
            mined_blocks: Mutex::new(Vec::new()),
        }
    }
}

/// Berechnet den exakten Node-Block-Reward unter Einhaltung der 36-Mio.-Supply-Grenze (20 Jahre)
pub fn calculate_node_block_reward_micro(epoch_index: u64) -> u64 {
    if epoch_index >= TOTAL_20Y_EPOCHS {
        return 0; // Nach 20 Jahren (701.280 Epochen) ist die Emission hart beendet
    }
    let halvings = epoch_index / HALVING_INTERVAL_EPOCHS;
    if halvings >= 5 {
        return 0;
    }
    INITIAL_NODE_REWARD_MICRO >> halvings
}

pub fn adjust_difficulty_bits(current_bits: u8, actual_elapsed_sec: u64) -> u8 {
    let clamped = current_bits.clamp(8, 28);
    if actual_elapsed_sec < MAINNET_EPOCH_SEC / 2 {
        (clamped + 1).min(28)
    } else if actual_elapsed_sec > MAINNET_EPOCH_SEC * 2 {
        clamped.saturating_sub(1).max(8)
    } else {
        clamped
    }
}

pub fn double_sha256_header(
    epoch_slot: u64,
    height: u64,
    prev_hash: &str,
    payload_root: &str,
    miner_address: &str,
    timestamp: u64,
    difficulty_bits: u8,
    nonce: u64,
    relayed_items: u64,
) -> [u8; 32] {
    let header = format!(
        "AFK_POW_V2|{}|{}|{}|{}|{}|{}|{}|{}|{}",
        epoch_slot, height, prev_hash, payload_root, miner_address, timestamp, difficulty_bits, nonce, relayed_items
    );
    let first = Sha256::digest(header.as_bytes());
    let second = Sha256::digest(first);
    let mut out = [0u8; 32];
    out.copy_from_slice(&second);
    out
}

pub fn hash_meets_difficulty(hash: &[u8; 32], difficulty_bits: u8) -> bool {
    let full_bytes = (difficulty_bits / 8) as usize;
    let rem_bits = difficulty_bits % 8;

    if full_bytes > 32 {
        return false;
    }
    for &b in &hash[..full_bytes] {
        if b != 0 {
            return false;
        }
    }
    if rem_bits > 0 && full_bytes < 32 {
        let mask = 0xFFu8 << (8 - rem_bits);
        if (hash[full_bytes] & mask) != 0 {
            return false;
        }
    }
    true
}

pub fn compute_payload_root(items: &[String]) -> String {
    let mut hasher = Sha256::new();
    if items.is_empty() {
        hasher.update(b"AFK_EMPTY_RELAY_POOL");
    } else {
        for item in items {
            hasher.update(item.as_bytes());
            hasher.update(b"|");
        }
    }
    hex::encode(hasher.finalize())
}

pub fn mine_micro_block(
    epoch_slot: u64,
    height: u64,
    prev_hash: &str,
    payload_root: &str,
    miner_address: &str,
    difficulty_bits: u8,
    relayed_items: u64,
    max_attempts: u64,
    hash_counter: Option<&AtomicU64>,
) -> Option<MicroBlock> {
    let timestamp = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs())
        .unwrap_or(0);
    let reward_micro = calculate_node_block_reward_micro(height);

    for nonce in 0..max_attempts {
        if let Some(counter) = hash_counter {
            counter.fetch_add(1, Ordering::Relaxed);
        }
        let digest = double_sha256_header(
            epoch_slot,
            height,
            prev_hash,
            payload_root,
            miner_address,
            timestamp,
            difficulty_bits,
            nonce,
            relayed_items,
        );
        if hash_meets_difficulty(&digest, difficulty_bits) {
            return Some(MicroBlock {
                epoch_slot,
                height,
                prev_hash: prev_hash.to_string(),
                payload_root: payload_root.to_string(),
                miner_address: miner_address.to_string(),
                timestamp,
                difficulty_bits,
                nonce,
                relayed_items,
                reward_micro,
                block_hash: hex::encode(digest),
            });
        }
    }
    None
}

pub fn verify_micro_block(block: &MicroBlock, require_relay_activity: bool) -> bool {
    if require_relay_activity && block.relayed_items == 0 {
        return false;
    }
    let expected_reward = calculate_node_block_reward_micro(block.height);
    if block.reward_micro != expected_reward {
        return false;
    }
    let digest = double_sha256_header(
        block.epoch_slot,
        block.height,
        &block.prev_hash,
        &block.payload_root,
        &block.miner_address,
        block.timestamp,
        block.difficulty_bits,
        block.nonce,
        block.relayed_items,
    );
    if hex::encode(digest) != block.block_hash {
        return false;
    }
    hash_meets_difficulty(&digest, block.difficulty_bits)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_20_year_supply_cap_and_halving() {
        assert_eq!(calculate_node_block_reward_micro(0), 2_000_000);
        assert_eq!(calculate_node_block_reward_micro(140_256), 1_000_000);
        assert_eq!(calculate_node_block_reward_micro(280_512), 500_000);
        assert_eq!(calculate_node_block_reward_micro(701_280), 0);

        let mut total_emitted: u64 = 0;
        for epoch in 0..TOTAL_20Y_EPOCHS {
            total_emitted += calculate_node_block_reward_micro(epoch);
        }
        assert!(total_emitted <= MAX_NODE_POOL_20Y_MICRO);
    }

    #[test]
    fn test_mine_and_verify_micro_block() {
        let root = compute_payload_root(&["claim_1".to_string()]);
        let block = mine_micro_block(
            100,
            1,
            "0000000000000000000000000000000000000000000000000000000000000000",
            &root,
            "afk1c4829a5615124c1f8702615fccdb97cd41f61fd5",
            10,
            1,
            100_000,
            None,
        )
        .expect("Block muss bei Difficulty 10 gefunden werden");
        assert!(verify_micro_block(&block, true));
    }
}
