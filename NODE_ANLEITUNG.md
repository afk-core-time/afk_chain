# Anleitung: Eigenen AFK-Node betreiben

Jeder PC, Laptop oder Mini-Rechner (z. B. Raspberry Pi) kann als Full-Node am Netzwerk teilnehmen und **0,02 % Relay-Gebühren** an weitergeleiteten Transaktionen verdienen.

## 1. Schnellstart
Starte das Node-Programm auf Port `9000`:
```bash
./start_node.sh
```
Oder direkt über Cargo:
```bash
cargo run --release -- 9000
```

Beim ersten Start erzeugt der Node automatisch seine eigene `afk1...`-Wallet und verbindet sich über die hinterlegten DNS-Seeds selbstständig mit dem Netzwerk.

## 2. Öffentlichen Zugang für Smartphones freischalten (optional)
Damit sich Smartphones aus dem Internet mit deinem Node verbinden können:
1. Richte in deinem Router eine **TCP-Portweiterleitung für Port 9000** auf deinen PC ein.
2. Erlaube Port `9000/tcp` in deiner lokalen Firewall.
3. Optional: Hinterlege deine DynDNS-Adresse in `seeds.txt`, damit andere Nodes dich direkt finden.
