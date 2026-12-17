use crate::rewards::MICRO_UNIT;
use aes_gcm::{
    aead::{Aead, KeyInit},
    Aes256Gcm, Nonce,
};
use argon2::Argon2;
use base64::{engine::general_purpose::STANDARD as B64, Engine as _};
use bip39::{Language, Mnemonic};
use ed25519_dalek::{Signer, SigningKey};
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
pub struct EncryptedWalletBackup {
    pub version: u8,
    pub kdf: String,
    pub cipher: String,
    pub salt_b64: String,
    pub nonce_b64: String,
    pub ciphertext_b64: String,
    pub public_address: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct AfkWallet {
    #[serde(default)]
    pub mnemonic: Option<String>,
    pub spend_secret: String,
    pub view_secret: String,
    #[serde(default)]
    pub public_key_hex: String,
    pub public_address: String,
    pub liquid_balance_micro: u64,
    pub vaults: Vec<TimeLockVault>,
}

impl AfkWallet {
    pub fn generate() -> Self {
        let mut rng = rand::thread_rng();
        let mut entropy = [0u8; 16]; // 128 Bit -> 12 BIP-39 Wörter
        rng.fill_bytes(&mut entropy);
        let mnemonic = Mnemonic::from_entropy_in(Language::English, &entropy)
            .expect("BIP-39 Entropie-Fehler");
        let phrase = mnemonic.to_string();
        Self::from_mnemonic(&phrase).expect("BIP-39 Ableitung fehlgeschlagen")
    }

    pub fn from_mnemonic(phrase: &str) -> Result<Self, &'static str> {
        let cleaned = phrase.split_whitespace().collect::<Vec<&str>>().join(" ");
        let mnemonic = Mnemonic::parse_in(Language::English, &cleaned)
            .map_err(|_| "Ungültige 12-Wörter-Seed-Phrase")?;
        let seed_64 = mnemonic.to_seed("");
        let mut seed_32 = [0u8; 32];
        seed_32.copy_from_slice(&seed_64[..32]);

        let mut wallet = Self::from_seed(seed_32);
        wallet.mnemonic = Some(cleaned);
        Ok(wallet)
    }

    pub fn from_seed(seed: [u8; 32]) -> Self {
        let signing_key = SigningKey::from_bytes(&seed);
        let verifying_key = signing_key.verifying_key();
        let public_key_hex = hex::encode(verifying_key.to_bytes());
        let spend_secret = hex::encode(seed);

        let mut h_view = Sha256::new();
        h_view.update(b"AFK_VIEW_KEY");
        h_view.update(seed);
        let view_secret = hex::encode(h_view.finalize());

        let mut h_pub = Sha256::new();
        h_pub.update(b"AFK_PUBLIC_ADDR");
        h_pub.update(verifying_key.to_bytes());
        h_pub.update(view_secret.as_bytes());
        let public_address = format!("afk1{}", &hex::encode(h_pub.finalize())[..40]);

        Self {
            mnemonic: None,
            spend_secret,
            view_secret,
            public_key_hex,
            public_address,
            liquid_balance_micro: 0,
            vaults: Vec::new(),
        }
    }

    pub fn encrypt_mnemonic(phrase: &str, password: &str) -> Result<EncryptedWalletBackup, &'static str> {
        if password.len() < 4 {
            return Err("Passwort muss mindestens 4 Zeichen lang sein");
        }
        let wallet = Self::from_mnemonic(phrase)?;
        let clean_phrase = wallet.mnemonic.unwrap_or_default();

        let mut rng = rand::thread_rng();
        let mut salt = [0u8; 16];
        let mut nonce_bytes = [0u8; 12];
        rng.fill_bytes(&mut salt);
        rng.fill_bytes(&mut nonce_bytes);

        let mut key = [0u8; 32];
        Argon2::default()
            .hash_password_into(password.as_bytes(), &salt, &mut key)
            .map_err(|_| "Argon2id Schlüsselableitung fehlgeschlagen")?;

        let cipher = Aes256Gcm::new_from_slice(&key).map_err(|_| "AES-Key Fehler")?;
        let nonce = Nonce::from_slice(&nonce_bytes);
        let ciphertext = cipher
            .encrypt(nonce, clean_phrase.as_bytes())
            .map_err(|_| "AES-256-GCM Verschlüsselung fehlgeschlagen")?;

        Ok(EncryptedWalletBackup {
            version: 1,
            kdf: "Argon2id".into(),
            cipher: "AES-256-GCM".into(),
            salt_b64: B64.encode(salt),
            nonce_b64: B64.encode(nonce_bytes),
            ciphertext_b64: B64.encode(ciphertext),
            public_address: wallet.public_address,
        })
    }

    pub fn decrypt_mnemonic(backup: &EncryptedWalletBackup, password: &str) -> Result<Self, &'static str> {
        let salt = B64.decode(&backup.salt_b64).map_err(|_| "Ungültiger Salt")?;
        let nonce_bytes = B64.decode(&backup.nonce_b64).map_err(|_| "Ungültige Nonce")?;
        let ciphertext = B64.decode(&backup.ciphertext_b64).map_err(|_| "Ungültige Daten")?;

        if nonce_bytes.len() != 12 {
            return Err("Ungültige Nonce-Länge");
        }

        let mut key = [0u8; 32];
        Argon2::default()
            .hash_password_into(password.as_bytes(), &salt, &mut key)
            .map_err(|_| "Argon2id Fehler")?;

        let cipher = Aes256Gcm::new_from_slice(&key).map_err(|_| "AES-Key Fehler")?;
        let nonce = Nonce::from_slice(&nonce_bytes);
        let plaintext = cipher
            .decrypt(nonce, ciphertext.as_ref())
            .map_err(|_| "Falsches Passwort oder beschädigte Wallet-Datei")?;

        let phrase = String::from_utf8(plaintext).map_err(|_| "UTF-8 Fehler")?;
        Self::from_mnemonic(&phrase)
    }

    pub fn sign_bytes(&self, payload: &[u8]) -> Result<String, &'static str> {
        let seed_vec = hex::decode(&self.spend_secret).map_err(|_| "Ungültiger Spend-Key")?;
        let seed: [u8; 32] = seed_vec.try_into().map_err(|_| "Seed muss 32 Bytes lang sein")?;
        let signing_key = SigningKey::from_bytes(&seed);
        let sig = signing_key.sign(payload);
        Ok(hex::encode(sig.to_bytes()))
    }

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

    pub fn owns_stealth_output(&self, output: &StealthOutput) -> bool {
        let mut h = Sha256::new();
        h.update(self.view_secret.as_bytes());
        h.update(output.ephemeral_pub.as_bytes());
        let shared = hex::encode(h.finalize());
        output.view_tag == shared[..8]
            && output.one_time_address == format!("stealth_{}", &shared[..32])
    }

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

    pub fn is_eligible_for_validator_bonus(&self, offline_epochs: u64) -> bool {
        self.total_balance_micro() >= MICRO_UNIT && offline_epochs >= 4
    }
}
