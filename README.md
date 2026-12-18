# AFK — TimeCoin (TIME)
> **Go AFK. Earn TIME.** — Eine energieeffiziente Mobile-First Peer-to-Peer-Blockchain für aktive Bildschirm-Pausen.

![Rust](https://shields.io)
![Flutter](https://shields.io)
![License](https://shields.io)

**AFK** kehrt das Prinzip herkömmlicher Blockchains um: Statt teurer Mining-Hardware und hohem Stromverbrauch belohnt das Netzwerk das bewusste Ausschalten des Smartphone-Displays im Alltag.

---

## Kernfunktionen

* **Zero-Bandwidth Standby:** Während das Display ausgeschaltet ist, erzeugt die App **0 Bytes** Netzlast. Abgeschlossene 15-Minuten-Epochen werden lokal gesammelt und beim Entsperren gebündelt eingereicht (*Lazy-Claim*).
* **Echter Android-Display-Sensor:** Erkennt automatisch über das System (`ACTION_SCREEN_OFF` / `ACTION_SCREEN_ON`), wann das Smartphone gesperrt und wieder entsperrt wird.
* **Echter AFK-Tisch & Rituale:** Starte gemeinsame Offline-Sessions mit Freunden per QR-Code (**+0,2x Gruppen-Bonus**) oder absolviere persönliche Fokus- und Feierabend-Rituale.
* **Sicherheit & Privatsphäre:** BIP-39 12-Wörter-Seed, lokale Verschlüsselung mit **Argon2id + AES-256-GCM**, **Ed25519**-Signaturen sowie einmalige **Stealth-Adressen (`stealth_...`)**.
* **Time-Lock-Spar-Tresore:** Sperre verdiente TIME-Coins freiwillig für 3, 6 oder 12 Monate mit fester Epochen-Laufzeit.
* **Ränge & 16 Meilensteine:** Verfolge deine eingesparte Bildschirmzeit (in Stunden und Minuten) und schalte 16 fein gestaffelte Errungenschaften frei.

---

## Tokenomics & Gebührenmodell

| Eigenschaft | Wert |
| :--- | :--- |
| **Währung & Einheiten** | TimeCoin (`TIME`), 8 Dezimalstellen (`1 TIME = 100.000.000 Micro-TIME`) |
| **Hard Cap (Obergrenze)** | **35.905.536 TIME** (20 Jahre / 701.280 Epochen à 15 Min., danach 0 % Inflation) |
| **Epochen-Ausschüttung** | **51,20 TIME** alle 15 Minuten (96 Epochen pro Tag) |
| **80 / 20 Verteilung** | **80 % (40,96 TIME):** bis zu 128 VRF-Hauptgewinner je `0,32 TIME`<br>**20 % (10,24 TIME):** gleichmäßig an alle übrigen Standby-Geräte |
| **Streak-Multiplikator** | **1,0x bis 2,5x** (inkl. `+0,2x` Gruppen-Bonus, gedeckelt bei `2,5x`) |
| **Transaktionsgebühr** | **0,10 %** (`99,90 %` Empfänger \| `0,05 %` Creator \| `0,02 %` Relay-Node \| `0,02 %` 30d-Pool \| `0,01 %` 24h-Pool) |
| **Ab Jahr 21** | **+0,15 % Node-Uptime-Zuschlag** für reine Light-Nodes (100 % an aktive Full-Nodes) |

---

## Schnellstart

### 1. Android-App installieren
1. Lade die aktuelle `app-release.apk` aus den [GitHub Releases](../../releases) herunter (oder baue sie selbst aus `afk_mobile/`).
2. Installiere die APK auf deinem Android-Smartphone, erstelle deinen 12-Wörter-Seed und schalte dein Display aus, um Epochen zu sammeln.

### 2. Eigenen PC-Node starten & 0,02 % Relay-Gebühren verdienen
Jeder PC, Laptop oder Raspberry Pi kann als Full-Node laufen und verbindet sich automatisch über DNS-Seeds mit dem Netzwerk:

```bash
git clone <DEINE-REPOSITORY-URL>
cd afk_chain
./start_node.sh
```

Ausführliche Hinweise zur Portfreigabe findest du in der [Node-Anleitung](NODE_ANLEITUNG.md).

---

## Dokumentation & Rechtliches
* [Whitepaper (WHITEPAPER.md)](WHITEPAPER.md) — Technisches Konzept & Konsensmodell
* [Node-Anleitung (NODE_ANLEITUNG.md)](NODE_ANLEITUNG.md) — Einrichtung eines eigenen Full-Nodes
* [Datenschutz (PRIVACY.md)](PRIVACY.md) — 100 % lokale Datenhaltung ohne zentrale Server
* [Lizenz (LICENSE)](LICENSE) — Open Source unter der MIT-Lizenz
