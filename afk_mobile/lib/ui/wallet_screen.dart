import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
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
final _recipientController = TextEditingController();
final _amountController = TextEditingController(text: '10');
Future _scanRecipientQr() async {
if (Platform.isLinux) {
final clip = await Clipboard.getData(Clipboard.kTextPlain);
final text = clip?.text?.trim() ?? '';
if (!mounted) return;
if (text.isNotEmpty) {
setState(() => _recipientController.text = text);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text('Adresse aus Zwischenablage eingefügt: $text')),
);
} else {
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('Linux-Desktop: Kopiere eine Adresse in die Zwischenablage.'),
),
);
}
return;
}
final scanned = await Navigator.of(context).push(
MaterialPageRoute(builder: (ctx) => const _QrScannerPage()),
);
if (scanned != null && scanned.isNotEmpty && mounted) {
setState(() => _recipientController.text = scanned.trim());
}
}
void _showQrModal({required String title, required String address, String? subtitle}) {
showDialog(
context: context,
builder: (ctx) => Dialog(
child: Padding(
padding: const EdgeInsets.all(20),
child: SizedBox(
width: 260,
child: Column(
mainAxisSize: MainAxisSize.min,
children: [
Text(
title,
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
textAlign: TextAlign.center,
),
if (subtitle != null) ...[
const SizedBox(height: 4),
Text(
subtitle,
style: const TextStyle(fontSize: 12, color: Colors.tealAccent),
textAlign: TextAlign.center,
),
],
const SizedBox(height: 16),
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(12),
),
child: QrImageView(
data: address,
version: QrVersions.auto,
size: 200.0,
),
),
const SizedBox(height: 12),
SelectableText(
address,
textAlign: TextAlign.center,
style: const TextStyle(fontSize: 12),
),
const SizedBox(height: 16),
Row(
mainAxisAlignment: MainAxisAlignment.spaceEvenly,
children: [
TextButton.icon(
onPressed: () {
Clipboard.setData(ClipboardData(text: address));
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(content: Text('Adresse kopiert!')),
);
},
icon: const Icon(Icons.copy, size: 16),
label: const Text('Kopieren'),
),
TextButton(
onPressed: () => Navigator.of(ctx).pop(),
child: const Text('Schließen'),
),
],
),
],
),
),
),
),
);
}
IconData _txIcon(String type) {
switch (type) {
case 'receive':
return Icons.south_west;
case 'claim':
return Icons.bolt;
case 'vault':
return Icons.lock;
default:
return Icons.north_east;
}
}
@override
Widget build(BuildContext context) {
final sendAmount = double.tryParse(_amountController.text) ?? 10.0;
final feePreview = widget.bridge.previewTransferFees(sendAmount);
final lockEpochs = widget.bridge.getVaultDurationEpochs(selectedVaultMonths);
return ListenableBuilder(
listenable: widget.appState,
builder: (context, child) {
final liquidTime = widget.appState.liquidTime;
final lockedTime = widget.appState.lockedTime;
final history = widget.appState.history;
final vaults = widget.appState.vaults;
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
avatar: Icon(
widget.appState.listenerActive ? Icons.hub : Icons.sync,
size: 14,
color: widget.appState.listenerActive ? Colors.tealAccent : Colors.amberAccent,
),
label: Text(
widget.appState.listenerActive
? 'P2P-Mesh Aktiv (Auto)'
: (widget.bridge.rustCoreConnected ? 'Suche Peers…' : 'Offline'),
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
const SizedBox(height: 12),
Text('Tresor-Gesamt: ${lockedTime.toStringAsFixed(4)} TIME'),
const SizedBox(height: 10),
Wrap(
spacing: 8,
runSpacing: 8,
children: [
OutlinedButton.icon(
onPressed: () => _showQrModal(
title: 'TimeCoin (TIME) empfangen',
address: widget.appState.walletAddress,
),
icon: const Icon(Icons.qr_code_2),
label: const Text('Empfangs-QR'),
),
FilledButton.tonalIcon(
onPressed: () {
final stealthAddr =
widget.bridge.generateStealthAddress(widget.mnemonic);
_showQrModal(
title: 'Einmalige Stealth-Adresse',
subtitle: 'Anonymes Empfangs-Tag (Privatsphäre-Schutz)',
address: stealthAddr,
);
},
icon: const Icon(Icons.visibility_off),
label: const Text('Stealth-QR'),
),
],
),
],
),
),
),
const SizedBox(height: 12),
Container(
padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
decoration: BoxDecoration(
color: Colors.teal.withValues(alpha: 0.10),
borderRadius: BorderRadius.circular(10),
border: Border.all(color: Colors.teal.withValues(alpha: 0.3)),
),
child: Row(
children: [
const Icon(Icons.wifi_tethering, size: 18, color: Colors.tealAccent),
const SizedBox(width: 10),
Expanded(
child: Text(
widget.appState.connectedSeedPeer != null && widget.appState.connectedSeedPeer!.isNotEmpty
? 'Dezentrales P2P-Netzwerk verbunden (${widget.appState.connectedSeedPeer})'
: 'Direktes User-zu-User P2P-Mesh aktiv (Auto-Discovery & UDP Hole-Punching)',
style: const TextStyle(fontSize: 12, color: Colors.tealAccent),
),
),
IconButton(
tooltip: 'Peers im Mesh neu suchen',
icon: const Icon(Icons.refresh, size: 18),
onPressed: () {
widget.appState.reconnectP2pMesh();
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(content: Text('P2P-Mesh nach aktiven Nutzern durchsucht.')),
);
},
),
],
),
),

const SizedBox(height: 12),
Card(
child: Padding(
padding: const EdgeInsets.all(14),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
const Icon(Icons.memory, color: Colors.amberAccent),
const SizedBox(width: 8),
const Expanded(
child: Text(
'Full-Node PoW-Mining',
style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
),
),
Switch(
value: widget.appState.nodeMinerRunning,
onChanged: (val) => widget.appState.toggleNodeMiner(val),
),
],
),
Text(
'Versiegelt 1 Micro-Block pro 15-Min.-Epoche (${widget.appState.nodeCurrentRewardTime.toStringAsFixed(2)} TIME Reward · Halving alle 4 J. · 35.9M Cap).',
style: TextStyle(fontSize: 12, color: Colors.grey),
),
const SizedBox(height: 10),
Wrap(
spacing: 12,
runSpacing: 6,
children: [
Chip(
label: Text('Hashrate: ${widget.appState.nodeHashrateKhs.toStringAsFixed(1)} kH/s', style: const TextStyle(fontSize: 11.5)),
),
Chip(
label: Text('Blöcke: ${widget.appState.nodeBlocksMined}', style: const TextStyle(fontSize: 11.5)),
),
Chip(
label: Text('Nächster Slot: ${widget.appState.nodeNextSlotSeconds}s', style: const TextStyle(fontSize: 11.5)),
),
],
),
const SizedBox(height: 8),
Row(
children: [
const Text('Difficulty:', style: TextStyle(fontSize: 12, color: Colors.grey)),
const SizedBox(width: 8),
for (final bits in [14, 16, 18, 20])
Padding(
padding: const EdgeInsets.only(right: 6),
child: ChoiceChip(
label: Text('$bits-Bit', style: const TextStyle(fontSize: 11)),
selected: widget.appState.nodeDifficultyBits == bits,
onSelected: (_) => widget.appState.setNodeDifficulty(bits),
),
),
],
),
if (widget.appState.nodeLastBlockHash.isNotEmpty) ...[
const SizedBox(height: 6),
Text(
'Letzter Block-Hash: ${widget.appState.nodeLastBlockHash.substring(0, 24)}…',
style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: Colors.tealAccent),
),
],
],
),
),
),

const Divider(height: 28),
const Text(
'Echter P2P-Transfer (TimeCoin senden)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
Row(
children: [
Expanded(
child: TextField(
controller: _recipientController,
decoration: const InputDecoration(
labelText: 'Empfänger-Wallet-Adresse (afk1... oder stealth...)',
border: OutlineInputBorder(),
isDense: true,
),
),
),
const SizedBox(width: 8),
IconButton.filledTonal(
tooltip: Platform.isLinux ? 'Aus Zwischenablage einfügen' : 'QR-Code scannen',
onPressed: _scanRecipientQr,
icon: Icon(Platform.isLinux ? Icons.content_paste : Icons.qr_code_scanner),
),
],
),
const SizedBox(height: 8),
TextField(
controller: _amountController,
keyboardType: TextInputType.number,
onChanged: (val) => setState(() {}),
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
? widget.bridge.generateStealthAddress(widget.mnemonic)
: _recipientController.text.trim();
final sent = widget.bridge.sendTimeViaP2p(
peerAddr: (widget.appState.connectedSeedPeer ?? 'auto-mesh'),
mnemonic: widget.mnemonic,
receiver: target,
amountTime: sendAmount,
nonce: widget.appState.nonce,
);
widget.appState.spendTime(
sendAmount,
receiver: target,
liveP2p: sent,
);
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text(sent
? '${sendAmount.toStringAsFixed(2)} TIME live per P2P an ${(widget.appState.connectedSeedPeer ?? 'auto-mesh')} gesendet!'
: 'Lokal abgebucht (Peer ${(widget.appState.connectedSeedPeer ?? 'auto-mesh')} war offline).'),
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
child: DropdownButton(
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
? () => widget.appState.lockInVault(
10.0,
months: selectedVaultMonths,
epochs: lockEpochs,
)
: null,
icon: const Icon(Icons.lock),
label: Text('10 TIME ($lockEpochs Ep.)'),
),
],
),
if (vaults.isNotEmpty) ...[
const SizedBox(height: 10),
...vaults.map(
(v) => Card(
color: Colors.teal.withValues(alpha: 0.1),
margin: const EdgeInsets.only(bottom: 6),
child: ListTile(
dense: true,
leading: const Icon(Icons.savings, color: Colors.tealAccent),
title: Text(
'${v.id} — ${v.amount.toStringAsFixed(2)} TIME (${v.months} Monate)',
style: const TextStyle(fontWeight: FontWeight.w600),
),
subtitle: Text('Fällig am ${v.unlockDate} (${v.epochs} Epochen)'),
),
),
),
],
const Divider(height: 28),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Transaktions-Historie',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Text(
'${history.length} Einträge',
style: const TextStyle(fontSize: 12, color: Colors.grey),
),
],
),
const SizedBox(height: 8),
if (history.isEmpty)
const Card(
child: Padding(
padding: EdgeInsets.all(16),
child: Text(
'Noch keine Bewegungen vorhanden. Sende TIME, lege einen Tresor an oder claime deine Offline-Epochen.',
style: TextStyle(fontSize: 13, color: Colors.grey),
),
),
)
else
...history.map(
(tx) => Card(
margin: const EdgeInsets.only(bottom: 8),
child: ListTile(
leading: CircleAvatar(
backgroundColor: tx.isIncoming
? Colors.teal.withValues(alpha: 0.2)
: Colors.amber.withValues(alpha: 0.15),
child: Icon(
_txIcon(tx.type),
color: tx.isIncoming ? Colors.tealAccent : Colors.amber,
),
),
title: Text(
tx.title,
style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
),
subtitle: Text(
'${tx.subtitle}\n${tx.timestamp}',
style: const TextStyle(fontSize: 12),
),
isThreeLine: true,
trailing: Text(
'${tx.isIncoming ? '+' : '-'}${tx.amount.toStringAsFixed(2)} TIME',
style: TextStyle(
fontWeight: FontWeight.bold,
color: tx.isIncoming ? Colors.tealAccent : Colors.orangeAccent,
),
),
),
),
),
],
);
},
);
}
}
class _QrScannerPage extends StatefulWidget {
const _QrScannerPage();
@override
State<_QrScannerPage> createState() => _QrScannerPageState();
}
class _QrScannerPageState extends State<_QrScannerPage> {
bool _handled = false;
@override
Widget build(BuildContext context) {
return Scaffold(
appBar: AppBar(title: const Text('Empfänger-QR-Code scannen')),
body: MobileScanner(
onDetect: (capture) {
if (_handled) return;
for (final barcode in capture.barcodes) {
final value = barcode.rawValue;
if (value != null && value.isNotEmpty) {
_handled = true;
Navigator.of(context).pop(value);
break;
}
}
},
),
);
}
}
