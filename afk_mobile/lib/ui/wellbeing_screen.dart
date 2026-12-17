import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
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

  String _formatCountdown(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _showTableQrDialog(BuildContext context, String tableCode, int participants) {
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
                const Text(
                  'Echter AFK-Tisch QR',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  '$participants Personen am Tisch (+0,2x Gruppen-Bonus)',
                  style: const TextStyle(fontSize: 12, color: Colors.tealAccent),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: QrImageView(
                    data: 'afk_table:$tableCode',
                    version: QrVersions.auto,
                    size: 190.0,
                  ),
                ),
                const SizedBox(height: 10),
                Text(tableCode, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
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
    return ListenableBuilder(
      listenable: appState,
      builder: (context, child) {
        final offlineEpochs = appState.offlineEpochs;
        final totalOfflineEpochs = appState.totalOfflineEpochs;
        final totalTimeEarned = appState.totalTimeEarned;
        final unspentLazyClaims = appState.unspentLazyClaims;
        final buddySessionActive = appState.buddySessionActive;
        final activeVaults = appState.activeVaults;
        final completedRituals = appState.completedRituals;
        final hasGroup = appState.activeTableCode != null || buddySessionActive;
        final remainingSec = appState.remainingEpochSeconds;
        final isRunning = appState.isPauseTimerRunning;
        final progress = 1.0 - (remainingSec / AfkAppState.epochDurationSec);
final todayEpochs = appState.todayOfflineEpochs;
final dayProgress = (todayEpochs / 8.0).clamp(0.0, 1.0);
final monthDays = appState.qualifiedDaysThisMonth;
final monthProgress = (monthDays / 20.0).clamp(0.0, 1.0);
final totalHours = (totalOfflineEpochs * 15) ~/ 60;
final achievements = [
(
title: 'Aller Anfang (15 Min.)',
desc: 'Erste 15-Minuten-Epoche erfolgreich abgeschlossen',
unlocked: totalOfflineEpochs >= 1,
progress: '${totalOfflineEpochs.clamp(0, 1)}/1 Ep.',
),
(
title: 'Erste Bildschirm-Pause (1 Std.)',
desc: '4 Epochen am Stück offline geblieben',
unlocked: offlineEpochs >= 4,
progress: '${offlineEpochs.clamp(0, 4)}/4 Ep.',
),
(
title: 'Doppelter Fokus (2 Std.)',
desc: '8 Epochen am Stück offline (2,0x Multiplikator)',
unlocked: offlineEpochs >= 8,
progress: '${offlineEpochs.clamp(0, 8)}/8 Ep.',
),
(
title: '2,5x Streak-Meister (4 Std.)',
desc: '16 Epochen ununterbrochen AFK geblieben',
unlocked: offlineEpochs >= 16,
progress: '${offlineEpochs.clamp(0, 16)}/16 Ep.',
),
(
title: '5 Stunden Auszeit',
desc: 'Insgesamt 5 Stunden Bildschirmzeit eingespart',
unlocked: totalHours >= 5,
progress: '${totalHours.clamp(0, 5)}/5 Std.',
),
(
title: '12 Stunden Freiheit',
desc: 'Einen halben Tag Bildschirmzeit eingespart',
unlocked: totalHours >= 12,
progress: '${totalHours.clamp(0, 12)}/12 Std.',
),
(
title: '24 Stunden Digital Detox',
desc: 'Einen ganzen Tag Bildschirmzeit eingespart',
unlocked: totalHours >= 24,
progress: '${totalHours.clamp(0, 24)}/24 Std.',
),
(
title: '50 Stunden Offline-Profi',
desc: '50 Stunden aktive Ruhezeit gesammelt',
unlocked: totalHours >= 50,
progress: '${totalHours.clamp(0, 50)}/50 Std.',
),
(
title: '100 Stunden Zeit-Meister',
desc: '100 Stunden Bildschirmzeit zurückgewonnen',
unlocked: totalHours >= 100,
progress: '${totalHours.clamp(0, 100)}/100 Std.',
),
(
title: 'Erstes Offline-Ritual',
desc: '1 persönliches Fokus- oder Feierabend-Ritual beendet',
unlocked: completedRituals >= 1,
progress: '${completedRituals.clamp(0, 1)}/1 Ritual',
),
(
title: 'Ritual-Gewohnheit',
desc: '5 Offline-Rituale erfolgreich durchgezogen',
unlocked: completedRituals >= 5,
progress: '${completedRituals.clamp(0, 5)}/5 Rituale',
),
(
title: 'Gemeinsam AFK',
desc: 'AFK-Tisch oder Buddy-Session gemeinsam genutzt',
unlocked: hasGroup,
progress: hasGroup ? '1/1 Aktiv' : '0/1 Aktiv',
),
(
title: 'Erster Zeit-Tresor',
desc: 'Ersten Time-Lock-Tresor angelegt',
unlocked: activeVaults >= 1,
progress: '${activeVaults.clamp(0, 1)}/1 Tresor',
),
(
title: 'Tresor-Stratege',
desc: '3 Time-Lock-Tresore parallel aufgebaut',
unlocked: activeVaults >= 3,
progress: '${activeVaults.clamp(0, 3)}/3 Tresore',
),
(
title: 'Erste 10 TIME',
desc: '10 TIME durch aktive Pausen verdient',
unlocked: totalTimeEarned >= 10,
progress: '${totalTimeEarned.toInt().clamp(0, 10)}/10 TIME',
),
(
title: '100 TIME Sammler',
desc: '100 TIME durch Pausen angespart',
unlocked: totalTimeEarned >= 100,
progress: '${totalTimeEarned.toInt().clamp(0, 100)}/100 TIME',
),
];
final unlockedCount = achievements.where((a) => a.unlocked).length;
return ListView(
padding: const EdgeInsets.all(16),
children: [
Card(
color: Colors.teal.withValues(alpha: 0.14),
child: ListTile(
leading: const CircleAvatar(
backgroundColor: Colors.teal,
child: Icon(Icons.military_tech, color: Colors.white),
),
title: Text(
'Rang: ${appState.userRankTitle}',
style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
),
subtitle: Text(appState.nextRankHint, style: const TextStyle(fontSize: 12)),
trailing: Chip(
avatar: const Icon(Icons.shield, size: 16, color: Colors.amber),
label: Text('${appState.streakShields} Schild'),
),
),
),
const SizedBox(height: 12),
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
const Text(
'Aktive 15-Min.-Epoche',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Chip(
label: Text(isRunning ? 'Läuft' : 'Pausiert'),
),
],
),
const SizedBox(height: 8),
Center(
child: Text(
_formatCountdown(remainingSec),
style: const TextStyle(
fontSize: 38,
fontWeight: FontWeight.bold,
color: Colors.tealAccent,
),
),
),
const SizedBox(height: 8),
LinearProgressIndicator(value: progress),
const SizedBox(height: 14),
Row(
children: [
Expanded(
child: FilledButton.icon(
onPressed: () => appState.togglePauseTimer(),
icon: Icon(isRunning ? Icons.pause : Icons.play_arrow),
label: Text(isRunning ? 'Pause anhalten' : 'AFK-Pause starten'),
),
),
const SizedBox(width: 8),
OutlinedButton.icon(
onPressed: () => appState.completeEpochNow(),
icon: const Icon(Icons.fast_forward),
label: const Text('+15m Test'),
),
],
),
],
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
'Echter AFK-Tisch (Gruppen-Session)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
if (appState.activeTableCode != null)
Chip(label: Text('${appState.tableParticipants} Personen')),
],
),
const SizedBox(height: 6),
Text(
appState.activeTableCode == null
? 'Legt eure Handys zusammen auf den Tisch: Alle erhalten +0,2x Bonus, solange niemand vorzeitig nachschaut.'
: 'Tisch aktiv (${appState.activeTableCode}): +0,2x Gruppen-Bonus läuft!',
style: const TextStyle(fontSize: 12, color: Colors.grey),
),
const SizedBox(height: 12),
if (appState.activeTableCode == null)
FilledButton.tonalIcon(
onPressed: () => appState.startAfkTable(),
icon: const Icon(Icons.groups),
label: const Text('AFK-Tisch per QR eröffnen'),
)
else
Wrap(
spacing: 8,
runSpacing: 8,
children: [
FilledButton.tonalIcon(
onPressed: () => _showTableQrDialog(
context,
appState.activeTableCode!,
appState.tableParticipants,
),
icon: const Icon(Icons.qr_code_2),
label: const Text('Tisch-QR'),
),
OutlinedButton.icon(
onPressed: () => appState.addTableGuest(),
icon: const Icon(Icons.person_add),
label: const Text('+1 Freund'),
),
OutlinedButton.icon(
onPressed: () {
final msg = appState.triggerTablePhonePeek();
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(content: Text(msg)),
);
},
icon: const Icon(Icons.visibility, color: Colors.amber),
label: const Text('Handy-Check (Test)'),
),
TextButton(
onPressed: () => appState.closeAfkTable(),
child: const Text('Beenden'),
),
],
),
],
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
'Persönliches Offline-Ritual',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
Chip(label: Text('${appState.completedRituals}× absolviert')),
],
),
const SizedBox(height: 8),
DropdownButton(
isExpanded: true,
value: appState.activeRitualName,
items: const [
DropdownMenuItem(
value: 'Digitaler Feierabend (21:00 – 07:00)',
child: Text('Digitaler Feierabend (21:00 – 07:00)'),
),
DropdownMenuItem(
value: 'Deep-Focus Block (90 Min. Arbeit/Lernen)',
child: Text('Deep-Focus Block (90 Min. Arbeit/Lernen)'),
),
DropdownMenuItem(
value: 'Wochenend-Detox (4 Std. Natur & Familie)',
child: Text('Wochenend-Detox (4 Std. Natur & Familie)'),
),
],
onChanged: (v) {
if (v != null) appState.selectRitual(v);
},
),
const SizedBox(height: 8),
FilledButton.tonalIcon(
onPressed: () {
appState.completeActiveRitual();
ScaffoldMessenger.of(context).showSnackBar(
const SnackBar(
content: Text('Ritual abgeschlossen! +2 Bonus-Epochen gutgeschrieben.'),
),
);
},
icon: const Icon(Icons.check_circle_outline),
label: const Text('Ritual abschließen (+2 Bonus-Epochen)'),
),
],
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
const Text(
'Bonus-Pool-Jackpots (24h & 30 Tage)',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
),
const SizedBox(height: 12),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text('24h-Pool (${appState.pool24hEstimate.toStringAsFixed(2)} TIME)'),
Text(
todayEpochs >= 8 ? 'Qualifiziert!' : '$todayEpochs/8 Epochen (2 Std.)',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: todayEpochs >= 8 ? Colors.tealAccent : Colors.amber,
),
),
],
),
const SizedBox(height: 6),
LinearProgressIndicator(value: dayProgress, color: Colors.tealAccent),
const SizedBox(height: 14),
Row(
mainAxisAlignment: MainAxisAlignment.spaceBetween,
children: [
Text('30d-Pool (${appState.pool30dEstimate.toStringAsFixed(2)} TIME)'),
Text(
monthDays >= 20 ? 'Qualifiziert!' : '$monthDays/20 Tage aktiv',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
color: monthDays >= 20 ? Colors.tealAccent : Colors.amber,
),
),
],
),
const SizedBox(height: 6),
LinearProgressIndicator(value: monthProgress, color: Colors.amber),
],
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
