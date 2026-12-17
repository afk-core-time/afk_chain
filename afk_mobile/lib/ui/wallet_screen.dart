import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/app_state.dart';
import '../services/node_bridge.dart';

class WalletScreen extends StatefulWidget {
  final AfkNodeBridge bridge;
  final AfkAppState appState;
  final String mnemonic;

  const WalletScreen({
    super.key,
    required this.bridge,
    required this.appState,
    required this.mnemonic,
  });

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  int selectedVaultMonths = 6;
  bool peerConnected = false;

  final _peerController = TextEditingController(text: '127.0.0.1:9000');
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController(text: '10');

  void _showReceiveQrDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: 240,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'TimeCoin (TIME) empfangen',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: QrImageView(
                    data: widget.appState.walletAddress,
                    version: QrVersions.auto,
                    size: 200.0,
                  ),
                ),
                const SizedBox(height: 12),
                SelectableText(
                  widget.appState.walletAddress,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Schließen'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sendAmount = double.tryParse(_amountController.text) ?? 10.0;
    final feePreview = widget.bridge.previewTransferFees(sendAmount);
    final lockEpochs = widget.bridge.getVaultDurationEpochs(selectedVaultMonths);

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final liquidTime = widget.appState.liquidTime;
        final lockedTime = widget.appState.lockedTime;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Verfügbares Guthaben', style: TextStyle(fontSize: 14)),
                        Chip(
                          label: Text(
                            peerConnected
                                ? 'P2P Verbunden (9000)'
                                : (widget.bridge.rustCoreConnected ? 'Rust-FFI Aktiv' : 'Offline'),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${liquidTime.toStringAsFixed(8)} TIME',
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      'Eigene Adresse: ${widget.appState.walletAddress}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Tresor: ${lockedTime.toStringAsFixed(4)} TIME'),
                        OutlinedButton.icon(
                          onPressed: _showReceiveQrDialog,
                          icon: const Icon(Icons.qr_code_2),
                          label: const Text('Empfangs-QR'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _peerController,
                    decoration: const InputDecoration(
                      labelText: 'Desktop-Node Peer (IP:Port)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: () {
                    final ok = widget.bridge.connectToPeerNode(
                      _peerController.text.trim(),
                      widget.appState.walletAddress,
                    );
                    setState(() => peerConnected = ok);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(ok
                            ? 'Verbunden mit ${_peerController.text}!'
                            : 'Node auf ${_peerController.text} nicht erreichbar.'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.link),
                  label: const Text('Verbinden'),
                ),
              ],
            ),
            const Divider(height: 28),
            const Text(
              'Echter P2P-Transfer (TimeCoin senden)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _recipientController,
              decoration: const InputDecoration(
                labelText: 'Empfänger-Wallet-Adresse (afk1... aus Terminal 9000)',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Betrag in TIME',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Empfänger erhält (99,90 %): ${feePreview['receiver']!.toStringAsFixed(4)} TIME '
              '(0,10 % Gebühr: 0,05 % Creator / 0,01 % 24h / 0,04 % 30d)',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: liquidTime >= sendAmount && sendAmount > 0
                  ? () {
                      final target = _recipientController.text.trim().isEmpty
                          ? 'stealth_demo_recipient_0001'
                          : _recipientController.text.trim();
                      final sent = widget.bridge.sendTimeViaP2p(
                        peerAddr: _peerController.text.trim(),
                        mnemonic: widget.mnemonic,
                        receiver: target,
                        amountTime: sendAmount,
                        nonce: widget.appState.nonce,
                      );
                      widget.appState.spendTime(sendAmount);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(sent
                              ? '${sendAmount.toStringAsFixed(2)} TIME live per P2P an ${_peerController.text} gesendet!'
                              : 'Lokal abgebucht (Peer ${_peerController.text} war offline).'),
                        ),
                      );
                    }
                  : null,
              icon: const Icon(Icons.send),
              label: const Text('TIME per P2P senden'),
            ),
            const Divider(height: 28),
            const Text(
              'Time-Lock-Spar-Tresor (3 / 6 / 12 Monate)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                Expanded(
                  child: DropdownButton<int>(
                    isExpanded: true,
                    value: selectedVaultMonths,
                    items: const [
                      DropdownMenuItem(value: 3, child: Text('3 Monate (8.640 Epochen)')),
                      DropdownMenuItem(value: 6, child: Text('6 Monate (17.280 Epochen)')),
                      DropdownMenuItem(value: 12, child: Text('12 Monate (34.560 Epochen)')),
                    ],
                    onChanged: (v) => setState(() => selectedVaultMonths = v ?? 6),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.tonalIcon(
                  onPressed: liquidTime >= 10.0
                  ? () => widget.appState.lockInVault(10.0)
: null,
icon: const Icon(Icons.lock),
label: Text('10 TIME ($lockEpochs Ep.)'),
),
],
),
],
);
},
);
}
}
