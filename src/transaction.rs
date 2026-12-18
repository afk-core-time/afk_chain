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
    #[serde(default)]
    pub stealth_output: Option<crate::wallet::StealthOutput>,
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
