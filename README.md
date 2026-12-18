# AFK — TimeCoin (TIME)

**Go AFK. Earn TIME.**
Eine dezentrale, energieeffiziente Zero-Backend P2P-Blockchain und Digital-Wellbeing-App für Smartphone und Desktop.

---

## Was ist AFK — TimeCoin?

**AFK** belohnt echte Bildschirm-Auszeiten statt Rechenstrom-Verschwendung. Sobald du dein Smartphone sperrst (`SCREEN_OFF`) und mindestens eine **15-Minuten-Epoche** lang nicht entsperrst (`USER_PRESENT`), erzeugt dein Gerät offline einen kryptografisch signierten **LazyClaim**. Sobald du wieder online bist, gleicht sich deine Wallet vollautomatisch über das verschlüsselte User-zu-User P2P-Mesh ab.

### Kernfunktionen (v1.0.0 Mainnet)
* **Zero-Backend & Privatsphäre:** Keine Registrierung, keine zentralen Server, keine Cloud-Konten. Alle Schlüssel bleiben lokal auf deinem Gerät (`BIP-39` 12-Wörter-Seed, verschlüsselt mit `Argon2id` + `AES-256-GCM`).
* **Dual-Key Stealth-Adressen:** Einmalige Empfangs-Tags (`Spend-Key` & `View-Key`) schützen deine Wallet-Historie vor neugierigen Blicken.
* **Natives Android Homescreen-Widget & Fokus-Schutzschild:**
  * Zeigt eingesparte Bildschirmzeit, Streak-Multiplikator und offene Epochen direkt auf dem Homescreen.
  * Das integrierte **Fokus-Schutzschild** filtert während des AFK-Minings störende Push-Nachrichten und lässt nur Anrufe, SMS und ausgewählte Messenger (Signal, WhatsApp, Telegram) durch. Display-Aufleuchten durch Push (`SCREEN_ON`) unterbricht keinen Streak.
* **AFK-Einsatz-Tisch & Freundes-Liga (inkl. Offline-QR):**
  * **Einsatz-Tisch:** Lege gemeinsam mit Freunden einen TIME-Einsatz für eine bestimmte Anzahl Epochen fest. Wer vorzeitig entsperrt, signiert automatisch eine faire Aufteilungs-Transaktion an alle Mitspieler.
  * **Freundes-Liga:** Teile Ed25519-signierte Wochen-Nachweise per QR-Code und verifiziere Freundes-Scores lokal ohne Server.
* **Full-Node PoW-Mining (Desktop & Server):**
  * PC- und Server-Betreiber sichern das P2P-Mesh durch leichtgewichtiges SHA-256 Doppel-Hash Micro-Block-Mining (maximal 1 Block pro 15-Minuten-Epochen-Slot, mit verifizierbarer Relay-Pflicht).

---

## Tokenomics & Mainnet-Parameter

| Parameter | Wert |
| :--- | :--- |
| **Coin / Ticker** | TimeCoin (`TIME`) |
| **Maximaler Supply** | `35.905.536 TIME` (hart gedeckelt) |
| **Emissionszeitraum** | `20 Jahre` (`701.280 Epochen` à `15 Minuten`) |
| **Aufteilung** | `80 %` Proof-of-AFK (`28.724.428,8 TIME`) · `20 %` Full-Node PoW (`7.181.107,2 TIME`) |
| **Node Block-Reward** | `26,4258 TIME` (Jahre 1–4), 4-Jahres-Halving alle `140.256 Epochen` |
| **P2P-Transport** | `AES-256-GCM` (`AFK_ENC_V1`), `64 KB` DoS-Limit, UDP NAT-Hole-Punching |
| **Creator-Wallet** | `afk1c4829a5615124c1f8702615fccdb97cd41f61fd5` |

---

## Installation & Schnellstart

### 1. Android Smartphone
1. Lade `AFK_Mobile_v1.0.0_Mainnet.apk` aus den [Releases](../../releases) herunter und installiere sie.
2. Erstelle einen neuen **12-Wörter-Seed (BIP-39)**, notiere ihn offline und vergib ein lokales Wallet-Passwort.
3. Optional: Füge das **AFK · TimeCoin Widget** zu deinem Homescreen hinzu und erlaube im Tab *Digital Wellbeing* dem Fokus-Schutzschild den *Nicht-stören*- & *Benachrichtigungs*-Zugriff.

### 2. Linux / Windows Full-Node & Headless Miner
```bash
# Prüfsumme verifizieren
sha256sum -c SHA256SUMS.txt

# Interaktiven Full-Node starten
./afk_chain-linux-x86_64

# Oder als Headless PoW-Miner im Hintergrund betreiben
./afk_chain-linux-x86_64 --mine --difficulty 18
```

---

## Selbst kompilieren (From Source)

### Voraussetzungen
* **Rust** (`stable` + `cargo-ndk` für Android `aarch64-linux-android`)
* **Flutter SDK** (`>= 3.24`)

### Build-Befehle
```bash
# 1. Rust-Core testen & bauen
cargo test --lib
cargo build --release

# 2. Android Shared Library & APK bauen
cargo ndk -t arm64-v8a -o afk_mobile/android/app/src/main/jniLibs build --release
cd afk_mobile
flutter build apk --release --target-platform android-arm64
```

---

## Offizielle SHA-256 Prüfsummen (`v1.0.0 Mainnet`)

Überprüfe vor der Installation die kryptografische Integrität der Release-Dateien:

```text
a6ceae5d733f5c2c4eff33144ee2004eb5dd4c91bdea1ac77d07314397d07f0f  afk_chain-linux-x86_64
efb37f7d0a6f8044a7859f3b1c51a7b32f90ce17a4bc34b38362a7cd4880b134  afk_chain-windows-x86_64.exe
f6ee0806bc08ff7a64a71759e4c5e82ae9322a42b5ece19d14974bb8ffc5c314  AFK_Gesamtdokumentation_v1.0.0_Mainnet.pdf
eef738f67fc79dcf717ef5796e9118b336361822aaa4e01cf4ab361149593aa0  AFK_Mobile_v1.0.0_Mainnet.apk
9f47ef582854365ce7cdbdd14369365719819889a3aa44c4db7b395e67f2f99f  genesis.json
```

---

## Lizenz
Veröffentlicht unter der [MIT License](LICENSE).
