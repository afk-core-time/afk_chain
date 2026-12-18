use crate::wallet::AfkWallet;
use ed25519_dalek::{Signature, Verifier, VerifyingKey};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct StakeTableSession {
    pub table_id: String,
    pub host_address: String,
    pub stake_micro: u64,
    pub duration_epochs: u64,
    pub created_ts: u64,
    pub participants: Vec<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SignedPenaltyTx {
    pub table_id: String,
    pub offender_address: String,
    pub offender_pubkey: String,
    pub stake_micro: u64,
    pub beneficiaries: Vec<String>,
    pub signature: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WeeklyScoreProof {
    pub week_id: String, // z. B. "2026-W51"
    pub wallet_address: String,
    pub pubkey_hex: String,
    pub nickname: String,
    pub offline_epochs: u64,
    pub saved_minutes: u64,
    pub signature: String,
}

impl StakeTableSession {
    pub fn new(host_address: &str, stake_micro: u64, duration_epochs: u64, now_ts: u64) -> Self {
        let mut h = Sha256::new();
        h.update(host_address.as_bytes());
        h.update(stake_micro.to_le_bytes());
        h.update(now_ts.to_le_bytes());
        let table_id = format!("table_{}", hex::encode(&h.finalize()[0..8]));

        Self {
            table_id,
            host_address: host_address.to_string(),
            stake_micro,
            duration_epochs,
            created_ts: now_ts,
            participants: vec![host_address.to_string()],
        }
    }

    /// Berechnet die Auszahlung pro diszipliniertem Teilnehmer, wenn jemand vorzeitig entsperrt
    pub fn calculate_payout_per_winner(&self, offender: &str) -> u64 {
        let winners: Vec<&String> = self
            .participants
            .iter()
            .filter(|p| p.as_str() != offender)
            .collect();
        if winners.is_empty() {
            0
        } else {
            self.stake_micro / (winners.len() as u64)
        }
    }
}

/// Signiert die bedingte Straf-Transaktion beim Beitreten zu einem Einsatz-Tisch
pub fn sign_table_penalty(
    wallet: &AfkWallet,
    table_id: &str,
    stake_micro: u64,
    beneficiaries: &[String],
) -> Result<SignedPenaltyTx, &'static str> {
    let payload = format!(
        "AFK_STAKE_PENALTY_V1:{}:{}:{}:{}",
        table_id,
        wallet.public_address,
        stake_micro,
        beneficiaries.join(",")
    );
    let signature = wallet.sign_bytes(payload.as_bytes())?;

    Ok(SignedPenaltyTx {
        table_id: table_id.to_string(),
        offender_address: wallet.public_address.clone(),
        offender_pubkey: wallet.public_key_hex.clone(),
        stake_micro,
        beneficiaries: beneficiaries.to_vec(),
        signature,
    })
}

/// Verifiziert eine signierte Tisch-Straftransaktion
pub fn verify_table_penalty(penalty: &SignedPenaltyTx) -> bool {
    let payload = format!(
        "AFK_STAKE_PENALTY_V1:{}:{}:{}:{}",
        penalty.table_id,
        penalty.offender_address,
        penalty.stake_micro,
        penalty.beneficiaries.join(",")
    );
    verify_ed25519_hex(&penalty.offender_pubkey, payload.as_bytes(), &penalty.signature)
}

/// Erzeugt eine kryptografisch signierte Wochen-Quittung für die Freundes-Liga
pub fn create_weekly_score_proof(
    wallet: &AfkWallet,
    week_id: &str,
    nickname: &str,
    offline_epochs: u64,
) -> Result<WeeklyScoreProof, &'static str> {
    let saved_minutes = offline_epochs * 15;
    let payload = format!(
        "AFK_LEAGUE_V1:{}:{}:{}:{}",
        week_id, wallet.public_address, offline_epochs, saved_minutes
    );
    let signature = wallet.sign_bytes(payload.as_bytes())?;

    Ok(WeeklyScoreProof {
        week_id: week_id.to_string(),
        wallet_address: wallet.public_address.clone(),
        pubkey_hex: wallet.public_key_hex.clone(),
        nickname: nickname.to_string(),
        offline_epochs,
        saved_minutes,
        signature,
    })
}

/// Prüft die Echtheit einer Wochen-Quittung eines Freundes
pub fn verify_weekly_score_proof(proof: &WeeklyScoreProof) -> bool {
    if proof.saved_minutes != proof.offline_epochs * 15 {
        return false;
    }
    let payload = format!(
        "AFK_LEAGUE_V1:{}:{}:{}:{}",
        proof.week_id, proof.wallet_address, proof.offline_epochs, proof.saved_minutes
    );
    verify_ed25519_hex(&proof.pubkey_hex, payload.as_bytes(), &proof.signature)
}

fn verify_ed25519_hex(pubkey_hex: &str, msg: &[u8], sig_hex: &str) -> bool {
    let Ok(pub_bytes) = hex::decode(pubkey_hex) else { return false };
    let Ok(sig_bytes) = hex::decode(sig_hex) else { return false };
    let Ok(pub_arr): Result<[u8; 32], _> = pub_bytes.try_into() else { return false };
    let Ok(sig_arr): Result<[u8; 64], _> = sig_bytes.try_into() else { return false };
    let Ok(vk) = VerifyingKey::from_bytes(&pub_arr) else { return false };
    vk.verify(msg, &Signature::from_bytes(&sig_arr)).is_ok()
}
