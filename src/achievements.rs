use crate::rewards::MICRO_UNIT;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Achievement {
    pub id: String,
    pub title: String,
    pub description: String,
    pub unlocked: bool,
    pub progress_text: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AchievementSummary {
    pub total_time_earned_micro: u64,
    pub saved_screen_minutes: u64,
    pub unlocked_count: usize,
    pub total_count: usize,
    pub achievements: Vec<Achievement>,
}

pub fn evaluate_achievements(
    total_offline_epochs: u64,
    max_streak_epochs: u64,
    active_vaults: usize,
    total_time_earned_micro: u64,
) -> AchievementSummary {
    let saved_minutes = total_offline_epochs * 15;
    let total_hours = saved_minutes / 60;
    let total_time = total_time_earned_micro / MICRO_UNIT;

    let list = vec![
        Achievement {
            id: "first_pause".into(),
            title: "Erste Bildschirm-Pause".into(),
            description: "1 Stunde (4 Epochen) am Stück offline".into(),
            unlocked: max_streak_epochs >= 4,
            progress_text: format!("{}/4 Ep.", max_streak_epochs.min(4)),
        },
        Achievement {
            id: "streak_master".into(),
            title: "2,5x Streak-Meister".into(),
            description: "4 Stunden (16 Epochen) ununterbrochen AFK".into(),
            unlocked: max_streak_epochs >= 16,
            progress_text: format!("{}/16 Ep.", max_streak_epochs.min(16)),
        },
        Achievement {
            id: "digital_detox_24h".into(),
            title: "24 Stunden Bildschirmzeit gespart".into(),
            description: "Insgesamt 24 Stunden aktive Pause erreicht".into(),
            unlocked: total_hours >= 24,
            progress_text: format!("{}/24 Std.", total_hours.min(24)),
        },
        Achievement {
            id: "hodl_vault".into(),
            title: "Zeit-Tresor-Sparer".into(),
            description: "Mindestens einen Time-Lock-Tresor angelegt".into(),
            unlocked: active_vaults >= 1,
            progress_text: format!("{}/1 Tresor", active_vaults.min(1)),
        },
        Achievement {
            id: "time_collector".into(),
            title: "TIME-Sammler".into(),
            description: "100 TIME durch aktive Pausen verdient".into(),
            unlocked: total_time >= 100,
            progress_text: format!("{}/100 TIME", total_time.min(100)),
        },
    ];

    let unlocked_count = list.iter().filter(|a| a.unlocked).count();
    let total_count = list.len();

    AchievementSummary {
        total_time_earned_micro,
        saved_screen_minutes: saved_minutes,
        unlocked_count,
        total_count,
        achievements: list,
    }
}
