import 'package:flutter/material.dart';
import '../services/health_export.dart';
import '../services/node_bridge.dart';

class WellbeingScreen extends StatefulWidget {
  final AfkNodeBridge bridge;

  const WellbeingScreen({super.key, required this.bridge});

  @override
  State<WellbeingScreen> createState() => _WellbeingScreenState();
}

class _WellbeingScreenState extends State<WellbeingScreen> {
  int offlineEpochs = 16; // 4 Stunden -> 2,5x Streak-Maximum
  int unspentLazyClaims = 14;
  bool buddySessionActive = true;
  int days1h = 22;
  int days2h = 21;
  int days4h = 12;

  final _nameController = TextEditingController();
  final _insuranceIdController = TextEditingController();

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
    return base > 2.5 ? 2.5 : base;
  }

  @override
  Widget build(BuildContext context) {
    final tier = widget.bridge.evaluateChallengeTier(
      days1h: days1h,
      days2h: days2h,
      days4h: days4h,
    );
    final tierLabel = ['Keine', 'Bronze', 'Silber', 'Gold'][tier];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Aktueller Offline-Streak: ${offlineEpochs * 15} Min.',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text('VRF-Multiplikator: ${currentMultiplier.toStringAsFixed(1)}× (Max. 2,5×)'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('AFK-Buddies Team-Session (+0,2× Bonus)'),
                  value: buddySessionActive,
                  onChanged: (v) => setState(() => buddySessionActive = v),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            title: Text('Lazy-Claim-Belege: $unspentLazyClaims Epochen gesammelt'),
            subtitle: const Text('0 Bytes Netzlast bis zum gebündelten Sammel-Claim'),
            trailing: FilledButton(
              onPressed: unspentLazyClaims > 0
                  ? () => setState(() => unspentLazyClaims = 0)
                  : null,
              child: const Text('Claimen'),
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
                const SizedBox(height: 4),
                Text('Qualifizierte Tage: $days2h Tage ≥ 2 Std. (Bronze: 15 | Silber: 20 | Gold: 25)'),
                Slider(
                min: 0,
max: 30,
divisions: 30,
value: days2h.toDouble(),
label: '$days2h Tage',
onChanged: (v) => setState(() {
days2h = v.round();
days1h = days2h;
days4h = days2h >= 25 ? days2h : 0;
}),
),
const SizedBox(height: 8),
TextField(
controller: _nameController,
decoration: const InputDecoration(
labelText: 'Optional: Name der versicherten Person',
border: OutlineInputBorder(),
isDense: true,
),
),
const SizedBox(height: 8),
TextField(
controller: _insuranceIdController,
decoration: const InputDecoration(
labelText: 'Optional: Versichertennummer',
border: OutlineInputBorder(),
isDense: true,
),
),
const SizedBox(height: 12),
FilledButton.icon(
onPressed: () async {
final export = HealthCertificateExport(
monthLabel: '2026-12',
tierName: tierLabel,
qualifiedDays: days2h,
hardwareSignatureShort: '9f8e7d6c5b4a3210',
insuredName: _nameController.text,
insuranceNumber: _insuranceIdController.text,
);
final savedPath = await export.generateAndSavePdf();
if (!context.mounted) return;
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
duration: const Duration(seconds: 6),
content: Text('PDF & QR-Code gespeichert unter:\n$savedPath'),
),
);
},
icon: const Icon(Icons.picture_as_pdf),
label: const Text('PDF-Zertifikat mit Prüf-QR-Code erstellen'),
),
],
),
),
),
],
);
}
}
