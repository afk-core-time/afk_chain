## Beschreibung / Description

- [ ] **Neuer Seed-Node für `peers.json` / Add Seed Node**
- [ ] **Bugfix / Verbesserung am Code / Code Contribution**

---

### Checkliste für neue `peers.json` Seed-Nodes

- [ ] Node läuft mit offiziellem Mainnet-Release (`v1.0.0`) und unveränderter `genesis.json`
- [ ] Ports **9000** (TCP/UDP) und **9005** (TCP/UDP) sind öffentlich erreichbar
- [ ] Der Node ist für den Dauerbetrieb (24/7) vorgesehen

#### Beispiel-Eintrag für `peers.json`
```json
{
  "peer_id": "AFK_Community_Seed_1",
  "multiaddr": "DEINE_IP_ODER_DOMAIN:9000",
  "relay_addr": "DEINE_IP_ODER_DOMAIN:9005",
  "role": "BootstrapRelay",
  "region": "EU"
}
```
