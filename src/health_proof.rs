use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ChallengeTier {
    None = 0,
    Bronze = 1, // 15 Tage/Monat je mind. 1 Std. (4 Epochen)
    Silver = 2, // 20 Tage/Monat je mind. 2 Std. (8 Epochen)
    Gold = 3,   // 25 Tage/Monat je mind. 4 Std. (16 Epochen)
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DailyStandbyRecord {
    pub day_of_month: u8,
    pub max_uninterrupted_epochs: u64,
    pub hardware_sig: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct HealthCertificate {
    pub month_label: String,
    pub tier: ChallengeTier,
    pub qualified_days: usize,
    pub optional_insured_name: Option<String>,
    pub optional_insurance_id: Option<String>,
    pub zk_qr_payload: String,
}

/// Aggregiert lokale Hardware-Belege zu einem anonymen Monats-Nachweis (§ 65a / § 20 SGB V)
/// Strikte Datentrennung: Es fließen keinerlei Wallet-Adressen oder TIME-Kontostände ein.
pub fn evaluate_monthly_challenge(
    month_label: &str,
    records: &[DailyStandbyRecord],
    optional_insured_name: Option<String>,
    optional_insurance_id: Option<String>,
) -> HealthCertificate {
    let days_1h = records.iter().filter(|r| r.max_uninterrupted_epochs >= 4).count();
    let days_2h = records.iter().filter(|r| r.max_uninterrupted_epochs >= 8).count();
    let days_4h = records.iter().filter(|r| r.max_uninterrupted_epochs >= 16).count();

    let (tier, qualified_days) = if days_4h >= 25 {
        (ChallengeTier::Gold, days_4h)
    } else if days_2h >= 20 {
        (ChallengeTier::Silver, days_2h)
    } else if days_1h >= 15 {
        (ChallengeTier::Bronze, days_1h)
    } else {
        (ChallengeTier::None, days_1h)
    };

    let mut hasher = Sha256::new();
    hasher.update(b"AFK_SGB_V_HEALTH_PROOF_V1");
    hasher.update(month_label.as_bytes());
    hasher.update(&[tier as u8]);
    for r in records {
        hasher.update(&[r.day_of_month]);
        hasher.update(r.max_uninterrupted_epochs.to_le_bytes());
        hasher.update(r.hardware_sig.as_bytes());
    }
    let proof_hash = hex::encode(hasher.finalize());

    let zk_qr_payload = format!(
        "AFK-HEALTH-V1|MONAT:{}|STUFE:{:?}|TAGE:{}|SIG:{}",
        month_label,
        tier,
        qualified_days,
        &proof_hash[..24]
    );

    HealthCertificate {
        month_label: month_label.to_string(),
        tier,
        qualified_days,
        optional_insured_name,
        optional_insurance_id,
        zk_qr_payload,
    }
}

/// C-ABI FFI-Schnittstelle für Flutter / Dart (node_bridge.dart)
#[no_mangle]
pub extern "C" fn afk_evaluate_tier_ffi(days_1h: u32, days_2h: u32, days_4h: u32) -> u8 {
    if days_4h >= 25 {
        3
    } else if days_2h >= 20 {
        2
    } else if days_1h >= 15 {
        1
    } else {
        0
    }
}
