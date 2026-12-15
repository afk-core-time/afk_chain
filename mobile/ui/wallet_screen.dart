import 'package:flutter/material.dart';
import '../services/node_bridge.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _bridge = AfkNodeBridge();
  double liquidTime = 42.50000000;
  double lockedTime = 100.00000000;
  int selectedVaultMonths = 6;

  @override
  Widget build(BuildContext context) {
    final feePreview = _bridge.previewTransferFees(10.0);

    return Scaffold(
      appBar: AppBar(title: const Text('AFK Wallet • TimeCoin (TIME)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Verfügbares Guthaben', style: TextStyle(fontSize: 14)),
                  Text('${liquidTime.toStringAsFixed(8)} TIME',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Im Time-Lock-Tresor: ${lockedTime.toStringAsFixed(2)} TIME (30d-Bonus aktiv)'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Time-Lock-Spar-Tresor (3 / 6 / 12 Monate)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          DropdownButton<int>(
            value: selectedVaultMonths,
            items: const [
              DropdownMenuItem(value: 3, child: Text('3 Monate (8.640 Epochen)')),
              DropdownMenuItem(value: 6, child: Text('6 Monate (17.280 Epochen)')),
              DropdownMenuItem(value: 12, child: Text('12 Monate (34.560 Epochen)')),
            ],
            onChanged: (v) => setState(() => selectedVaultMonths = v ?? 6),
          ),
          ElevatedButton.icon(
            onPressed: () {
              if (liquidTime >= 10.0) {
                setState(() {
                  liquidTime -= 10.0;
                  lockedTime += 10.0;
                });
              }
            },
            icon: const Icon(Icons.lock),
            label: const Text('10 TIME im Tresor sperren'),
          ),
          const Divider(height: 32),
          const Text('P2P-Transfer & Orderbuch (0,10 % Mikrogebühr)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          Text('Beispiel 10 TIME senden -> Empfänger erhält ${feePreview['receiver']!.toStringAsFixed(4)} TIME '
              '(inkl. Stealth-Adresse & Dandelion++)'),
        ],
      ),
    );
  }
}
