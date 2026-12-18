import 'dart:io';
import 'package:flutter/material.dart';
import 'services/app_state.dart';
import 'services/node_bridge.dart';
import 'ui/wallet_screen.dart';
import 'ui/wellbeing_screen.dart';
import 'ui/social_screen.dart';
void main() {
runApp(const AfkApp());
}
class AfkApp extends StatefulWidget {
const AfkApp({super.key});
@override
State createState() => _AfkAppState();
}
class _AfkAppState extends State {
final AfkNodeBridge _bridge = AfkNodeBridge();
AfkAppState? _appState;
String? _activeMnemonic;
int _selectedIndex = 0;
File _backupFile() {
final home = Platform.environment['HOME'];
if (home != null && Directory(home).existsSync()) {
return File('$home/.afk_mobile_wallet.enc.json');
}
return File('${Directory.systemTemp.path}/afk_mobile_wallet.enc.json');
}
void _showBackupSheet() {
final phrase = _activeMnemonic;
if (phrase == null || phrase.isEmpty) return;
final words = phrase.split(' ');
showDialog(
context: context,
builder: (ctx) => AlertDialog(
title: const Text('12-Wörter-Seed Backup (BIP-39)'),
content: SizedBox(
width: 340,
child: Column(
mainAxisSize: MainAxisSize.min,
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Notiere diese 12 Wörter offline in genau dieser Reihenfolge:',
style: TextStyle(fontSize: 13, color: Colors.grey),
),
const SizedBox(height: 12),
Wrap(
spacing: 8,
runSpacing: 8,
children: List.generate(
words.length,
(i) => Chip(label: Text('${i + 1}. ${words[i]}')),
),
),
],
),
),
actions: [
TextButton(
onPressed: () => Navigator.of(ctx).pop(),
child: const Text('Schließen'),
),
],
),
);
}
@override
Widget build(BuildContext context) {
return MaterialApp(
title: 'AFK — TimeCoin (TIME)',
debugShowCheckedModeBanner: false,
theme: ThemeData(
colorSchemeSeed: Colors.teal,
useMaterial3: true,
brightness: Brightness.dark,
),
home: _appState == null
? _WalletAuthScreen(
bridge: _bridge,
backupFile: _backupFile(),
onUnlocked: (address, mnemonic) {
setState(() {
_appState = AfkAppState(walletAddress: address, bridge: _bridge);
_activeMnemonic = mnemonic;
});
},
)
: Scaffold(
appBar: AppBar(
title: const Text('AFK — Go AFK. Earn TIME.'),
actions: [
if (_activeMnemonic != null && _activeMnemonic!.isNotEmpty)
IconButton(
tooltip: '12-Wörter-Seed anzeigen',
icon: const Icon(Icons.key),
onPressed: _showBackupSheet,
),
],
),
body: [
WalletScreen(
bridge: _bridge,
appState: _appState!,
mnemonic: _activeMnemonic ?? '',
),
WellbeingScreen(
bridge: _bridge,
appState: _appState!,
),
SocialScreen(
  bridge: _bridge,
  appState: _appState!,
  mnemonic: _activeMnemonic ?? '',
),
][_selectedIndex],
bottomNavigationBar: NavigationBar(
selectedIndex: _selectedIndex,
onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
destinations: const [
NavigationDestination(
icon: Icon(Icons.account_balance_wallet_outlined),
selectedIcon: Icon(Icons.account_balance_wallet),
label: 'TIME Wallet',
),
NavigationDestination(
icon: Icon(Icons.self_improvement_outlined),
selectedIcon: Icon(Icons.self_improvement),
label: 'Digital Wellbeing',
),
NavigationDestination(
  icon: Icon(Icons.groups_outlined),
  selectedIcon: Icon(Icons.groups),
  label: 'Freunde & Tisch',
),
],
),
),
);
}
}
class _WalletAuthScreen extends StatefulWidget {
final AfkNodeBridge bridge;
final File backupFile;
final void Function(String address, String mnemonic) onUnlocked;
const _WalletAuthScreen({
required this.bridge,
required this.backupFile,
required this.onUnlocked,
});
@override
State<_WalletAuthScreen> createState() => _WalletAuthScreenState();
}
class _WalletAuthScreenState extends State<_WalletAuthScreen> {
late String _generatedMnemonic;
bool _restoreMode = false;
bool _hasExistingBackup = false;
String? _errorMsg;
final _passwordCtrl = TextEditingController();
final _confirmCtrl = TextEditingController();
final _restoreCtrl = TextEditingController();
@override
void initState() {
super.initState();
_generatedMnemonic = widget.bridge.generateBip39Mnemonic();
_hasExistingBackup = widget.backupFile.existsSync();
}
void _unlockExisting() {
final jsonStr = widget.backupFile.readAsStringSync();
final res = widget.bridge.decryptWalletBackup(jsonStr, _passwordCtrl.text);
if (res == null) {
setState(() => _errorMsg = 'Falsches Passwort!');
return;
}
widget.onUnlocked(res['address']!, res['mnemonic']!);
}
void _createOrRestore() {
final phrase = _restoreMode ? _restoreCtrl.text.trim() : _generatedMnemonic;
final pass = _passwordCtrl.text;
if (pass.length < 4) {
setState(() => _errorMsg = 'Passwort muss mindestens 4 Zeichen haben.');
return;
}
if (pass != _confirmCtrl.text) {
setState(() => _errorMsg = 'Passwörter stimmen nicht überein.');
return;
}
final addr = widget.bridge.deriveAddressFromMnemonic(phrase);
if (addr == null) {
setState(() => _errorMsg = 'Ungültige 12-Wörter-Seed-Phrase (BIP-39).');
return;
}
final encryptedJson = widget.bridge.encryptWalletBackup(phrase, pass);
if (encryptedJson == null) {
setState(() => _errorMsg = 'Verschlüsselung fehlgeschlagen.');
return;
}
widget.backupFile.writeAsStringSync(encryptedJson);
widget.onUnlocked(addr, phrase);
}
@override
Widget build(BuildContext context) {
final words = _generatedMnemonic.split(' ');
return Scaffold(
appBar: AppBar(title: const Text('AFK — Wallet Sicherheit')),
body: ListView(
padding: const EdgeInsets.all(20),
children: [
if (_hasExistingBackup) ...[
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Verschlüsselte Wallet entsperren',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
const Text(
'Geschützt mit Argon2id + AES-256-GCM',
style: TextStyle(fontSize: 12, color: Colors.tealAccent),
),
const SizedBox(height: 14),
TextField(
controller: _passwordCtrl,
obscureText: true,
decoration: const InputDecoration(
labelText: 'Wallet-Passwort',
border: OutlineInputBorder(),
),
),
if (_errorMsg != null) ...[
const SizedBox(height: 8),
Text(_errorMsg!, style: const TextStyle(color: Colors.redAccent)),
],
const SizedBox(height: 14),
Row(
children: [
Expanded(
child: FilledButton.icon(
onPressed: _unlockExisting,
icon: const Icon(Icons.lock_open),
label: const Text('Entsperren'),
),
),
const SizedBox(width: 8),
TextButton(
onPressed: () {
setState(() {
_hasExistingBackup = false;
_errorMsg = null;
_passwordCtrl.clear();
});
},
child: const Text('Neu / Wiederherstellen'),
),
],
),
],
),
),
),
] else ...[
SegmentedButton(
segments: const [
ButtonSegment(value: false, label: Text('Neue 12 Wörter'), icon: Icon(Icons.auto_awesome)),
ButtonSegment(value: true, label: Text('Seed importieren'), icon: Icon(Icons.restore)),
],
selected: {_restoreMode},
onSelectionChanged: (s) => setState(() {
_restoreMode = s.first;
_errorMsg = null;
}),
),
const SizedBox(height: 16),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
if (!_restoreMode) ...[
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Dein 12-Wörter-Seed (BIP-39)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
IconButton(
tooltip: 'Neue Wörter würfeln',
icon: const Icon(Icons.refresh),
onPressed: () => setState(() {
_generatedMnemonic = widget.bridge.generateBip39Mnemonic();
}),
),
],
),
const SizedBox(height: 8),
Wrap(
spacing: 6,
runSpacing: 6,
children: List.generate(
words.length,
(i) => Chip(
label: Text('${i + 1}. ${words[i]}', style: const TextStyle(fontSize: 12)),
),
),
),
] else ...[
const Text(
'12-Wörter-Seed eingeben',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
TextField(
controller: _restoreCtrl,
maxLines: 3,
decoration: const InputDecoration(
hintText: 'Wort1 Wort2 Wort3 ... (12 englische BIP-39 Wörter)',
border: OutlineInputBorder(),
),
),
],
const Divider(height: 28),
const Text(
'Wallet per Passwort verschlüsseln (Argon2id + AES-256-GCM)',
style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
),
const SizedBox(height: 10),
TextField(
controller: _passwordCtrl,
obscureText: true,
decoration: const InputDecoration(
labelText: 'Neues Passwort (mind. 4 Zeichen)',
border: OutlineInputBorder(),
isDense: true,
),
),
const SizedBox(height: 10),
TextField(
controller: _confirmCtrl,
obscureText: true,
decoration: const InputDecoration(
labelText: 'Passwort bestätigen',
border: OutlineInputBorder(),
isDense: true,
),
),
if (_errorMsg != null) ...[
const SizedBox(height: 8),
Text(_errorMsg!, style: const TextStyle(color: Colors.redAccent)),
],
const SizedBox(height: 16),
SizedBox(
width: double.infinity,
child: FilledButton.icon(
onPressed: _createOrRestore,
icon: const Icon(Icons.shield),
label: const Text('Verschlüsseln & Wallet starten'),
),
),
],
),
),
),
],
],
),
);
}
}
