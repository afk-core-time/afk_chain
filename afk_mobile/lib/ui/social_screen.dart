import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/app_state.dart';
import '../services/node_bridge.dart';

class SocialScreen extends StatefulWidget {
  final AfkNodeBridge bridge;
  final AfkAppState appState;
  final String mnemonic;

  const SocialScreen({
    super.key,
    required this.bridge,
    required this.appState,
    required this.mnemonic,
  });

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen> {
  final _stakeCtrl = TextEditingController(text: '5.0');
  final _epochsCtrl = TextEditingController(text: '8');
  final _friendAddrCtrl = TextEditingController();
  final _joinTableCtrl = TextEditingController();
  final _nicknameCtrl = TextEditingController();
  final _importProofCtrl = TextEditingController();

  String? _lastCreatedTableJson;
  String? _myLatestProofJson;

  @override
  void initState() {
    super.initState();
    _nicknameCtrl.text = widget.appState.leagueNickname;
    widget.appState.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.appState.removeListener(_onStateChanged);
    _stakeCtrl.dispose();
    _epochsCtrl.dispose();
    _friendAddrCtrl.dispose();
    _joinTableCtrl.dispose();
    _nicknameCtrl.dispose();
    _importProofCtrl.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.teal,
      ),
    );
  }

  void _createTable() {
    final stake = double.tryParse(_stakeCtrl.text.replaceAll(',', '.')) ?? 5.0;
    final epochs = int.tryParse(_epochsCtrl.text) ?? 8;
    final session = widget.appState.createOrJoinStakeTable(
      stakeTime: stake.clamp(0.1, 10000.0),
      durationEpochs: epochs.clamp(1, 96),
      existingTableJson: _joinTableCtrl.text.trim().isEmpty ? null : _joinTableCtrl.text.trim(),
    );
    if (session != null) {
      setState(() {
        _lastCreatedTableJson = const JsonEncoder.withIndent('  ').convert(session);
        _joinTableCtrl.clear();
      });
      _snack('AFK-Einsatz-Tisch ${session['table_id']} aktiv!');
    }
  }

  void _generateMyProof() {
    final proof = widget.appState.publishMyWeeklyScore(
      widget.mnemonic,
      _nicknameCtrl.text,
    );
    if (proof != null) {
      final pretty = const JsonEncoder.withIndent('  ').convert(proof);
      setState(() => _myLatestProofJson = pretty);
      Clipboard.setData(ClipboardData(text: pretty));
      _snack('Wochen-Score mit Ed25519 signiert & in Zwischenablage kopiert!');
    } else {
      _snack('Signatur fehlgeschlagen – prüfe den Wallet-Seed.', isError: true);
    }
  }

  void _importFriendProof() {
    final ok = widget.appState.importAndVerifyFriendScore(_importProofCtrl.text);
    if (ok) {
      _importProofCtrl.clear();
      _snack('Freundes-Score kryptografisch verifiziert & zur Liga hinzugefügt!');
    } else {
      _snack('Ungültige Signatur oder fehlerhaftes Proof-JSON!', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final weekId = state.currentWeekId();
return ListView(
padding: const EdgeInsets.all(16),
children: [
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
const Icon(Icons.table_restaurant, color: Colors.amberAccent),
const SizedBox(width: 8),
const Expanded(
child: Text(
'AFK-Einsatz-Tisch (Commitment)',
style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
),
),
if (state.activeTableCode != null)
Chip(
label: Text(state.activeTableCode!),
backgroundColor: Colors.teal.withValues(alpha: 0.25),
),
],
),
const SizedBox(height: 6),
const Text(
'Legt gemeinsam einen TIME-Einsatz fest. Wer vor Ablauf der Epochen entsperrt, signiert eine faire Aufteilung an alle anderen Mitspieler.',
style: TextStyle(fontSize: 12.5, color: Colors.grey),
),
const SizedBox(height: 14),
if (state.activeTableCode == null) ...[
Row(
children: [
Expanded(
child: TextField(
controller: _stakeCtrl,
keyboardType: const TextInputType.numberWithOptions(decimal: true),
decoration: const InputDecoration(
labelText: 'Einsatz (TIME)',
border: OutlineInputBorder(),
isDense: true,
),
),
),
const SizedBox(width: 10),
Expanded(
child: TextField(
controller: _epochsCtrl,
keyboardType: TextInputType.number,
decoration: const InputDecoration(
labelText: 'Dauer (Epochen à 15m)',
border: OutlineInputBorder(),
isDense: true,
),
),
),
],
),
const SizedBox(height: 10),
TextField(
controller: _joinTableCtrl,
maxLines: 2,
decoration: const InputDecoration(
labelText: 'Optional: Tisch-JSON vom Host einfügen zum Beitreten',
border: OutlineInputBorder(),
isDense: true,
),
),
const SizedBox(height: 12),
SizedBox(
width: double.infinity,
child: FilledButton.icon(
onPressed: _createTable,
icon: const Icon(Icons.add_circle_outline),
label: const Text('Einsatz-Tisch starten / beitreten'),
),
),
] else ...[
Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.black26,
borderRadius: BorderRadius.circular(10),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Einsatz: ${state.activeTableStakeTime.toStringAsFixed(2)} TIME · Dauer: ${state.activeTableDurationEpochs} Epochen (${state.activeTableDurationEpochs * 15} Min.)',
style: const TextStyle(fontWeight: FontWeight.w600),
),
const SizedBox(height: 4),
Text(
'Aktive Mitspieler am Tisch: ${state.tableParticipants}',
style: const TextStyle(fontSize: 12.5, color: Colors.tealAccent),
),
],
),
),
const SizedBox(height: 12),
Row(
children: [
Expanded(
child: TextField(
controller: _friendAddrCtrl,
decoration: const InputDecoration(
hintText: 'Freundes-Adresse (afk1...)',
border: OutlineInputBorder(),
isDense: true,
),
),
),
const SizedBox(width: 8),
FilledButton.tonal(
onPressed: () {
state.addTableFriendAddress(_friendAddrCtrl.text);
_friendAddrCtrl.clear();
},
child: const Text('Hinzufügen'),
),
],
),
if (state.tableBeneficiaries.isNotEmpty) ...[
const SizedBox(height: 8),
Wrap(
spacing: 6,
runSpacing: 6,
children: state.tableBeneficiaries
.map((addr) => Chip(
label: Text(
addr.length > 16 ? '${addr.substring(0, 12)}…' : addr,
style: const TextStyle(fontSize: 11),
),
))
.toList(),
),
],
const SizedBox(height: 12),
Wrap(
spacing: 8,
runSpacing: 8,
children: [
if (_lastCreatedTableJson != null)
OutlinedButton.icon(
onPressed: () {
Clipboard.setData(ClipboardData(text: _lastCreatedTableJson!));
_snack('Tisch-Einladungs-JSON kopiert!');
},
icon: const Icon(Icons.copy, size: 16),
label: const Text('Einladung kopieren'),
),
FilledButton.icon(
style: FilledButton.styleFrom(backgroundColor: Colors.deepOrange),
onPressed: () {
final tx = state.triggerTablePenalty(widget.mnemonic);
if (tx != null) {
_snack('Penalty-Transaktion signiert & verbucht!');
}
},
icon: const Icon(Icons.gavel, size: 16),
label: const Text('Handy genutzt (Penalty signieren)'),
),
TextButton(
onPressed: state.leaveStakeTable,
child: const Text('Tisch beenden'),
),
],
),
if (state.lastPenaltyTxJson != null) ...[
const SizedBox(height: 10),
Container(
width: double.infinity,
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: Colors.redAccent.withValues(alpha: 0.12),
borderRadius: BorderRadius.circular(8),
),
child: SelectableText(
state.lastPenaltyTxJson!,
style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
),
),
],
],
],
),
),
),
const SizedBox(height: 16),
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Row(
children: [
const Icon(Icons.emoji_events, color: Colors.tealAccent),
const SizedBox(width: 8),
Expanded(
child: Text(
'Wöchentliche Freundes-Liga ($weekId)',
style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
),
),
],
),
const SizedBox(height: 6),
const Text(
'Teile deinen Ed25519-signierten Wochen-Nachweis mit Freunden. Jeder importierte Score wird lokal kryptografisch auf Echtheit geprüft.',
style: TextStyle(fontSize: 12.5, color: Colors.grey),
),
const SizedBox(height: 14),
Row(
children: [
Expanded(
child: TextField(
controller: _nicknameCtrl,
decoration: const InputDecoration(
labelText: 'Dein Liga-Nickname',
border: OutlineInputBorder(),
isDense: true,
),
),
),
const SizedBox(width: 8),
FilledButton.icon(
onPressed: _generateMyProof,
icon: const Icon(Icons.verified_user, size: 18),
label: const Text('Score signieren'),
),
],
),
if (_myLatestProofJson != null) ...[
const SizedBox(height: 10),
Container(
width: double.infinity,
padding: const EdgeInsets.all(10),
decoration: BoxDecoration(
color: Colors.teal.withValues(alpha: 0.12),
borderRadius: BorderRadius.circular(8),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Dein signierter Proof (bereits in Zwischenablage):',
style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.tealAccent),
),
const SizedBox(height: 4),
SelectableText(
_myLatestProofJson!,
maxLines: 5,
style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5),
),
],
),
),
],
const Divider(height: 24),
TextField(
controller: _importProofCtrl,
maxLines: 3,
decoration: const InputDecoration(
labelText: 'Freundes-Proof (JSON) einfügen & verifizieren',
border: OutlineInputBorder(),
isDense: true,
),
),
const SizedBox(height: 8),
SizedBox(
width: double.infinity,
child: FilledButton.tonalIcon(
onPressed: _importFriendProof,
icon: const Icon(Icons.fact_check),
label: const Text('Signatur prüfen & in Rangliste aufnehmen'),
),
),
const SizedBox(height: 16),
const Text(
'Verifizierte Rangliste',
style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
),
const SizedBox(height: 8),
if (state.leagueEntries.isEmpty)
const Text(
'Noch keine Scores eingetragen. Signiere zuerst deinen eigenen Stand!',
style: TextStyle(fontSize: 12.5, color: Colors.grey),
)
else
...List.generate(state.leagueEntries.length, (idx) {
final entry = state.leagueEntries[idx];
final epochs = (entry['offline_epochs'] as num?)?.toInt() ?? 0;
final hours = (epochs * 15) / 60.0;
final isMe = entry['address'] == state.walletAddress;
return ListTile(
dense: true,
contentPadding: EdgeInsets.zero,
leading: CircleAvatar(
radius: 14,
backgroundColor: idx == 0 ? Colors.amber : Colors.teal,
child: Text(
'${idx + 1}',
style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black),
),
),
title: Row(
children: [
Text(
'${entry['nickname'] ?? 'Pionier'}${isMe ? ' (Du)' : ''}',
style: const TextStyle(fontWeight: FontWeight.bold),
),
const SizedBox(width: 6),
const Icon(Icons.verified, size: 15, color: Colors.tealAccent),
],
),
subtitle: Text(
'${entry['address']}',
maxLines: 1,
overflow: TextOverflow.ellipsis,
style: const TextStyle(fontSize: 11, color: Colors.grey),
),
trailing: Text(
'$epochs Ep. (${hours.toStringAsFixed(1)}h)',
style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.tealAccent),
),
);
}),
],
),
),
),
],
);
}
}
