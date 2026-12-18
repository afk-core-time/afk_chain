use serde::{Deserialize, Serialize};

pub const MICRO_UNIT: u64 = 100_000_000;
pub const EPOCH_REWARD_MICRO: u64 = 4_096_000_000; // 80% AFK-Pool (28.724.428,80 TIME / 701.280 Epochen)
pub const MAIN_WINNER_SLOTS: usize = 128;
pub const MAIN_WINNER_PRIZE_MICRO: u64 = 25_600_000; // (80% von EPOCH_REWARD_MICRO) / 128 Slots = 0.256 TIME
pub const NON_WINNER_POOL_MICRO: u64 = 819_200_000;  // 20% von EPOCH_REWARD_MICRO = 8.192 TIME/Epoche
pub const TOTAL_MINTING_EPOCHS: u64 = 701_280;
pub const CREATOR_WALLET_ADDRESS: &str = "afk1c4829a5615124c1f8702615fccdb97cd41f61fd5";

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
