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
