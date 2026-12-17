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
pub struct UserMilestones {
    pub total_time_earned_micro: u64,
    pub total_offline_epochs: u64,
    pub saved_screen_minutes: u64,
    pub unlocked_count: usize,
    pub total_count: usize,
    pub achievements: Vec<Achievement>,
}

pub fn evaluate_user_milestones(
    current_streak_epochs: u64,
    total_offline_epochs: u64,
    total_time_earned_micro: u64,
    active_vaults_count: usize,
    completed_rituals: u64,
    has_group_session: bool,
) -> UserMilestones {
    let saved_minutes = total_offline_epochs * 15;
    let saved_hours = saved_minutes / 60;
    let earned_time = total_time_earned_micro / 100_000_000;

    let achievements = vec![
        Achievement {
            id: "first_15m".into(),
            title: "Aller Anfang (15 Min.)".into(),
            description: "Erste 15-Minuten-Epoche erfolgreich offline abgeschlossen".into(),
            unlocked: total_offline_epochs >= 1,
            progress_text: format!("{}/1 Ep.", total_offline_epochs.min(1)),
        },
        Achievement {
            id: "first_hour".into(),
            title: "Erste Bildschirm-Pause (1 Std.)".into(),
            description: "4 Epochen am Stück offline geblieben".into(),
            unlocked: current_streak_epochs >= 4,
            progress_text: format!("{}/4 Ep.", current_streak_epochs.min(4)),
        },
        Achievement {
            id: "double_focus".into(),
            title: "Doppelter Fokus (2 Std.)".into(),
            description: "8 Epochen am Stück offline (2,0x Multiplikator)".into(),
            unlocked: current_streak_epochs >= 8,
            progress_text: format!("{}/8 Ep.", current_streak_epochs.min(8)),
        },
        Achievement {
            id: "streak_master".into(),
            title: "2,5x Streak-Meister (4 Std.)".into(),
            description: "16 Epochen ununterbrochen AFK geblieben".into(),
            unlocked: current_streak_epochs >= 16,
            progress_text: format!("{}/16 Ep.", current_streak_epochs.min(16)),
        },
        Achievement {
            id: "saved_5h".into(),
            title: "5 Stunden Auszeit".into(),
            description: "Insgesamt 5 Stunden Bildschirmzeit eingespart".into(),
            unlocked: saved_hours >= 5,
            progress_text: format!("{}/5 Std.", saved_hours.min(5)),
        },
        Achievement {
            id: "saved_12h".into(),
            title: "12 Stunden Freiheit".into(),
            description: "Einen halben Tag Bildschirmzeit eingespart".into(),
            unlocked: saved_hours >= 12,
            progress_text: format!("{}/12 Std.", saved_hours.min(12)),
        },
        Achievement {
            id: "saved_24h".into(),
            title: "24 Stunden Digital Detox".into(),
            description: "Einen ganzen Tag Bildschirmzeit eingespart".into(),
            unlocked: saved_hours >= 24,
            progress_text: format!("{}/24 Std.", saved_hours.min(24)),
        },
        Achievement {
            id: "saved_50h".into(),
            title: "50 Stunden Offline-Profi".into(),
            description: "50 Stunden aktive Ruhezeit gesammelt".into(),
            unlocked: saved_hours >= 50,
            progress_text: format!("{}/50 Std.", saved_hours.min(50)),
        },
        Achievement {
            id: "saved_100h".into(),
            title: "100 Stunden Zeit-Meister".into(),
            description: "100 Stunden Bildschirmzeit zurückgewonnen".into(),
            unlocked: saved_hours >= 100,
            progress_text: format!("{}/100 Std.", saved_hours.min(100)),
        },
        Achievement {
            id: "ritual_1".into(),
            title: "Erstes Offline-Ritual".into(),
            description: "1 persönliches Fokus- oder Feierabend-Ritual beendet".into(),
            unlocked: completed_rituals >= 1,
            progress_text: format!("{}/1 Ritual", completed_rituals.min(1)),
        },
        Achievement {
            id: "ritual_5".into(),
            title: "Ritual-Gewohnheit".into(),
            description: "5 Offline-Rituale erfolgreich durchgezogen".into(),
            unlocked: completed_rituals >= 5,
            progress_text: format!("{}/5 Rituale", completed_rituals.min(5)),
        },
        Achievement {
            id: "social_afk".into(),
            title: "Gemeinsam AFK".into(),
            description: "AFK-Tisch oder Buddy-Session gemeinsam genutzt".into(),
            unlocked: has_group_session,
            progress_text: if has_group_session { "1/1 Aktiv".into() } else { "0/1 Aktiv".into() },
        },
        Achievement {
            id: "vault_1".into(),
            title: "Erster Zeit-Tresor".into(),
            description: "Ersten Time-Lock-Tresor angelegt".into(),
            unlocked: active_vaults_count >= 1,
            progress_text: format!("{}/1 Tresor", active_vaults_count.min(1)),
        },
        Achievement {
            id: "vault_3".into(),
            title: "Tresor-Stratege".into(),
            description: "3 Time-Lock-Tresore parallel aufgebaut".into(),
            unlocked: active_vaults_count >= 3,
            progress_text: format!("{}/3 Tresore", active_vaults_count.min(3)),
        },
        Achievement {
            id: "time_10".into(),
            title: "Erste 10 TIME".into(),
            description: "10 TIME durch aktive Bildschirm-Pausen verdient".into(),
            unlocked: earned_time >= 10,
            progress_text: format!("{}/10 TIME", earned_time.min(10)),
        },
        Achievement {
            id: "time_100".into(),
            title: "100 TIME Sammler".into(),
            description: "100 TIME durch Pausen angespart".into(),
            unlocked: earned_time >= 100,
            progress_text: format!("{}/100 TIME", earned_time.min(100)),
        },
    ];

    let unlocked_count = achievements.iter().filter(|a| a.unlocked).count();
    let total_count = achievements.len();

    UserMilestones {
        total_time_earned_micro,
        total_offline_epochs,
        saved_screen_minutes: saved_minutes,
        unlocked_count,
        total_count,
        achievements,
    }
}

pub fn evaluate_achievements(
    total_offline_epochs: u64,
    current_streak_epochs: u64,
    active_vaults_count: usize,
    total_time_earned_micro: u64,
) -> UserMilestones {
    evaluate_user_milestones(
        current_streak_epochs,
        total_offline_epochs,
        total_time_earned_micro,
        active_vaults_count,
        0,
        false,
    )
}
