import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../services/node_bridge.dart';
class WellbeingScreen extends StatelessWidget {
final AfkNodeBridge bridge;
final AfkAppState appState;
const WellbeingScreen({
super.key,
required this.bridge,
required this.appState,
});
double _currentMultiplier(int offlineEpochs, bool buddySessionActive) {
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
String _formatSavedScreenTime(int totalEpochs) {
final totalMinutes = totalEpochs * 15;
final hours = totalMinutes ~/ 60;
final minutes = totalMinutes % 60;
return '$hours Std. $minutes Min.';
}
@override
Widget build(BuildContext context) {
return ListenableBuilder(
listenable: appState,
builder: (context, _) {
final offlineEpochs = appState.offlineEpochs;
final totalOfflineEpochs = appState.totalOfflineEpochs;
final totalTimeEarned = appState.totalTimeEarned;
final unspentLazyClaims = appState.unspentLazyClaims;
final buddySessionActive = appState.buddySessionActive;
final activeVaults = appState.activeVaults;
final totalHours = (totalOfflineEpochs * 15) ~/ 60;
final achievements = [
(
title: 'Erste Bildschirm-Pause',
desc: '1 Std. (4 Epochen) am Stück offline',
unlocked: offlineEpochs >= 4,
progress: '${offlineEpochs.clamp(0, 4)}/4 Ep.',
),
(
title: '2,5x Streak-Meister',
desc: '4 Std. (16 Epochen) ununterbrochen AFK',
unlocked: offlineEpochs >= 16,
progress: '${offlineEpochs.clamp(0, 16)}/16 Ep.',
),
(
title: '24h Bildschirmzeit gespart',
desc: '24 Stunden gesamte Pause erreicht',
unlocked: totalHours >= 24,
progress: '${totalHours.clamp(0, 24)}/24 Std.',
),
(
title: 'Zeit-Tresor-Sparer',
desc: 'Mindestens einen Time-Lock-Tresor angelegt',
unlocked: activeVaults >= 1,
progress: '${activeVaults.clamp(0, 1)}/1 Tresor',
),
(
title: 'TIME-Sammler',
desc: '100 TIME durch aktive Pausen verdient',
unlocked: totalTimeEarned >= 100,
progress: '${totalTimeEarned.toInt().clamp(0, 100)}/100 TIME',
),
];
final unlockedCount = achievements.where((a) => a.unlocked).length;
return ListView(
padding: const EdgeInsets.all(16),
children: [
Card(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Aktueller Offline-Streak: ${offlineEpochs * 15} Min.',
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
),
const SizedBox(height: 6),
Text(
'VRF-Multiplikator: ${_currentMultiplier(offlineEpochs, buddySessionActive).toStringAsFixed(1)}x (Max. 2,5x)',
),
SwitchListTile(
contentPadding: EdgeInsets.zero,
title: const Text('AFK-Buddies Team-Session (+0,2x Bonus)'),
value: buddySessionActive,
onChanged: (v) => appState.setBuddySession(v),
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
? () => appState.claimLazyEpochs()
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
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
const Text(
'Errungenschaften',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Chip(
label: Text('$unlockedCount / ${achievements.length}'),
),
],
),
const SizedBox(height: 12),
Row(
children: [
Expanded(
child: Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.teal.withValues(alpha: 0.15),
borderRadius: BorderRadius.circular(10),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Verdientes TIME',
style: TextStyle(fontSize: 12, color: Colors.grey),
),
const SizedBox(height: 4),
Text(
'${totalTimeEarned.toStringAsFixed(4)} TIME',
style: const TextStyle(
fontSize: 16,
fontWeight: FontWeight.bold,
color: Colors.tealAccent,
),
),
],
),
),
),
const SizedBox(width: 10),
Expanded(
child: Container(
padding: const EdgeInsets.all(12),
decoration: BoxDecoration(
color: Colors.amber.withValues(alpha: 0.12),
borderRadius: BorderRadius.circular(10),
),
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Eingesparte Zeit',
style: TextStyle(fontSize: 12, color: Colors.grey),
),
const SizedBox(height: 4),
Text(
_formatSavedScreenTime(totalOfflineEpochs),
style: const TextStyle(
fontSize: 16,
fontWeight: FontWeight.bold,
color: Colors.amber,
),
),
],
),
),
),
],
),
const Divider(height: 24),
...achievements.map(
(a) => ListTile(
contentPadding: EdgeInsets.zero,
leading: Icon(
a.unlocked ? Icons.emoji_events : Icons.lock_outline,
color: a.unlocked ? Colors.amber : Colors.grey,
),
title: Text(
a.title,
style: TextStyle(
fontWeight: FontWeight.w600,
color: a.unlocked ? null : Colors.grey,
),
),
subtitle: Text(a.desc, style: const TextStyle(fontSize: 12)),
trailing: Text(
a.progress,
style: TextStyle(
fontWeight: FontWeight.bold,
color: a.unlocked ? Colors.tealAccent : Colors.grey,
),
),
),
),
],
),
),
),
],
);
},
);
}
}
