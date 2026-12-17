# AFK — TimeCoin (TIME)
**Eine energieeffiziente Mobile-First Peer-to-Peer-Blockchain für aktive Bildschirm-Pausen**

## 1. Leitidee
Moderne Smartphones binden Aufmerksamkeit im Minutentakt. **AFK** (*„Go AFK. Earn TIME.“*) kehrt das Prinzip herkömmlicher Blockchains um: Statt teurer Spezial-Hardware und hohem Stromverbrauch belohnt das Netzwerk das bewusste Ausschalten des Smartphone-Displays im Alltag.

## 2. Tokenomics & Hard Cap
* **Währung:** TimeCoin (`TIME`), unterteilt in 8 Dezimalstellen (`1 TIME = 100.000.000 Micro-TIME`).
* **Epochen-Takt:** Jede Epoche dauert exakt **15 Minuten** (96 Epochen pro Tag).
* **Ausgabe & Obergrenze:** Über 20 Jahre (701.280 Epochen) werden pro Epoche **51,20 TIME** ausgeschüttet. Daraus ergibt sich ein unveränderliches Hard Cap von **35.905.536 TIME**. Ab Jahr 21 beträgt die Neuemission 0 %.
* **80/20-Verteilung:**
  * **80 % (40,96 TIME):** Verlosung per Verifiable Random Function (VRF) an bis zu 128 aktive Standby-Geräte (je **0,32 TIME**).
  * **20 % (10,24 TIME):** Gleichmäßige Aufteilung unter allen übrigen aktiven Standby-Geräten der Epoche.
* **Streak-Multiplikator:** Längere zusammenhängende Offline-Phasen erhöhen die VRF-Gewinnwahrscheinlichkeit von **1,0x** bis maximal **2,5x** (inklusive **+0,2x** Gruppen-Bonus bei gemeinsamen AFK-Sessions).

## 3. Gebührenmodell & Node-Anreize
* **Transaktionsgebühr (0,10 %):** Der Empfänger erhält stets **99,90 %**. Die 0,10 % verteilen sich auf:
  * **0,05 %** Projekt- & Entwicklungs-Wallet
  * **0,02 %** Weiterleitender PC-Node (sofortiger Relay-Anreiz ab Epoche 1)
  * **0,02 %** 30-Tage-Aktivitäts-Pool (mind. 20 aktive Tage/Monat)
  * **0,01 %** 24-Stunden-Aktivitäts-Pool (mind. 2 Stunden/Tag)
* **Nachhaltigkeit ab Jahr 21:** Nach Ende der Coin-Ausschüttung greift ein **+0,15 % Node-Uptime-Zuschlag** für reine Light-Nodes, der zu 100 % an aktive Full-Nodes fließt.

## 4. Zero-Bandwidth-Architektur & Privatsphäre
* **0 Bytes im Standby:** Während das Display ausgeschaltet ist, erzeugt das Smartphone keinerlei Netzwerkverkehr. Abgeschlossene Epochen werden lokal gesammelt und beim nächsten Entsperren gebündelt eingereicht (*Lazy-Claim*).
* **Kryptografie:** Ed25519-Signaturen, BIP-39 12-Wörter-Seeds, Argon2id + AES-256-GCM lokale Wallet-Verschlüsselung sowie einmalige Stealth-Empfangsadressen (`stealth_...`).
