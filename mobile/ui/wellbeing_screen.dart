import 'package:flutter/material.dart';
import '../services/health_export.dart';
import '../services/node_bridge.dart';

class WellbeingScreen extends StatefulWidget {
  const WellbeingScreen({super.key});

  @override
  State<WellbeingScreen> createState() => _WellbeingScreenState();
}

class _WellbeingScreenState extends State<WellbeingScreen> {
  final _bridge = AfkNodeBridge();
  int offlineEpochs = 16; // 4 Stunden -> 2,5x Streak-Maximum
  int unspentLazyClaims = 14;
  bool buddySessionActive = true;
  int days1h = 22;
  int days2h = 21;
  int days4h = 12;

  double get currentMultiplier {
    double base = 1.0;
    if (offlineEpochs >= 16) {
    base = 2.5;
} else if (offlineEpochs >= 8) {
base = 2.0;
} else if (offlineEpochs >= 4) {
base = 1.5;
}
if (buddySessionActive) base += 0.2;
return base > 2.5 ? 2.5 : base; // Gedeckelt beim regulären 2,5x Maximum
}
@override
Widget build(BuildContext context) {
final tier = _bridge.evaluateChallengeTier(days1h: days1h, days2h: days2h, days4h: days4h);
final tierLabel = ['Keine', 'Bronze', 'Silber', 'Gold'][tier];
return Scaffold(
appBar: AppBar(title: const Text('Go AFK • Digital Wellbeing')),
body: ListView(
padding: const EdgeInsets.all(16),
children: [
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text('Aktueller Offline-Streak: ${offlineEpochs * 15} Min.',
style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
Text('VRF-Multiplikator: ${currentMultiplier.toStringAsFixed(1)}× (Max. 2,5×)'),
Text('AFK-Buddies (+0,2× Team-Bonus): ${buddySessionActive ? "Aktiv" : "Inaktiv"}'),
],
),
),
),
const SizedBox(height: 12),
Card(
child: ListTile(
title: Text('Lazy-Claim-Belege: $unspentLazyClaims Epochen gesammelt'),
subtitle: const Text('0 Bytes Netzlast bis zum gebündelten Sammel-Claim'),
trailing: ElevatedButton(
onPressed: unspentLazyClaims > 0
? () => setState(() => unspentLazyClaims = 0)
: null,
child: const Text('Jetzt claimen'),
),
),
),
const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text('Krankenkassen-Bonusprogramm: Stufe $tierLabel',
style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
Text('Qualifizierte Tage: $days2h Tage ≥ 2 Std. (Silber-Ziel: 20 Tage)'),
const SizedBox(height: 8),
ElevatedButton.icon(
onPressed: () {
final export = HealthCertificateExport(
monthLabel: '2026-12',
tierName: tierLabel,
qualifiedDays: days2h,
hardwareSignatureShort: '9f8e7d6c5b4a3210',
);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Zertifikat erstellt: ${export.buildQrPayload()}')),
);
},
icon: const Icon(Icons.qr_code),
label: const Text('Anonymes PDF & QR-Zertifikat exportieren'),
),
],
),
),
),
],
),
);
}
}
