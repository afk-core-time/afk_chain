use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Transaction {
    pub sender: String,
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
