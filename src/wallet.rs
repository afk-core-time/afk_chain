use crate::rewards::MICRO_UNIT;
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
    /// 1 Monat = 2.880 Epochen (30 Tage à 96 Epochen)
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
pub struct AfkWallet {
    pub spend_secret: String,
    pub view_secret: String,
    pub public_address: String,
    pub liquid_balance_micro: u64,
    pub vaults: Vec<TimeLockVault>,
}

impl AfkWallet {
    pub fn generate() -> Self {
        let mut rng = rand::thread_rng();
        let mut seed = [0u8; 32];
        rng.fill_bytes(&mut seed);

        let spend_secret = hex::encode(seed);
        let mut h_view = Sha256::new();
        h_view.update(b"AFK_VIEW_KEY");
        h_view.update(seed);
        let view_secret = hex::encode(h_view.finalize());

        let mut h_pub = Sha256::new();
        h_pub.update(b"AFK_PUBLIC_ADDR");
        h_pub.update(spend_secret.as_bytes());
        h_pub.update(view_secret.as_bytes());
        let public_address = format!("afk1{}", &hex::encode(h_pub.finalize())[..40]);

        Self {
            spend_secret,
            view_secret,
            public_address,
            liquid_balance_micro: 0,
            vaults: Vec::new(),
        }
    }

    /// Erzeugt eine einmalige Stealth-Adresse für den Empfänger (Kapitel 5)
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

    /// Prüft über den geheimen View-Key, ob ein Stealth-Eingang zu dieser Wallet gehört
    pub fn owns_stealth_output(&self, output: &StealthOutput) -> bool {
        let mut h = Sha256::new();
        h.update(self.view_secret.as_bytes());
        h.update(output.ephemeral_pub.as_bytes());
        let shared = hex::encode(h.finalize());
        output.view_tag == shared[..8] && output.one_time_address == format!("stealth_{}", &shared[..32])
    }

    /// Sperrt TIME im Time-Lock-Spar-Tresor für 3, 6 oder 12 Monate (Kapitel 12.12)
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
/// Eintrittsticket für 24h/30d-Validator-Bonus (Kapitel 12.5 & 12.12): >= 1,00 TIME (inkl. Tresor) & >= 4 Offline-Epochen
pub fn is_eligible_for_validator_bonus(&self, offline_epochs: u64) -> bool {
self.total_balance_micro() >= MICRO_UNIT && offline_epochs >= 4
}
}
