import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'node_bridge.dart';

class VaultItem {
  final String id;
  final double amount;
  final int months;
  final int epochs;
  final String unlockDate;

  VaultItem({
    required this.id,
    required this.amount,
    required this.months,
    required this.epochs,
    required this.unlockDate,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'months': months,
        'epochs': epochs,
        'unlockDate': unlockDate,
      };

  factory VaultItem.fromJson(Map<String, dynamic> json) => VaultItem(
        id: (json['id'] as String?) ?? 'Tresor',
        amount: (json['amount'] as num?)?.toDouble() ?? 10.0,
        months: (json['months'] as num?)?.toInt() ?? 6,
        epochs: (json['epochs'] as num?)?.toInt() ?? 17280,
        unlockDate: (json['unlockDate'] as String?) ?? '',
      );
}

class TxRecord {
  final String type;
  final String title;
  final String subtitle;
  final double amount;
  final bool isIncoming;
  final String timestamp;

  TxRecord({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isIncoming,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'title': title,
        'subtitle': subtitle,
        'amount': amount,
        'isIncoming': isIncoming,
        'timestamp': timestamp,
      };

  factory TxRecord.fromJson(Map<String, dynamic> json) => TxRecord(
        type: (json['type'] as String?) ?? 'send',
        title: (json['title'] as String?) ?? 'Transaktion',
        subtitle: (json['subtitle'] as String?) ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        isIncoming: (json['isIncoming'] as bool?) ?? false,
        timestamp: (json['timestamp'] as String?) ?? '',
      );
}

class AfkAppState extends ChangeNotifier {
  static const EventChannel _screenChannel = EventChannel('afk_chain/screen_events');

  final String walletAddress;
  final AfkNodeBridge? bridge;

  // Saubere Produktions-Startwerte (0.0 TIME)
  double liquidTime = 0.0;
  double lockedTime = 0.0;
  int activeVaults = 0;
  int nonce = 1;

  int offlineEpochs = 0;
  int totalOfflineEpochs = 0;
  double totalTimeEarned = 0.0;
  int unspentLazyClaims = 0;
  bool buddySessionActive = false;

  int todayOfflineEpochs = 0;
  int qualifiedDaysThisMonth = 0;
  int streakShields = 0;
  double pool24hEstimate = 0.0;
  double pool30dEstimate = 0.0;

  String? activeTableCode;
  int tableParticipants = 1;
  String activeRitualName = 'Digitaler Feierabend (21:00 – 07:00)';
  int completedRituals = 0;

  List<TxRecord> history = [];
  List<VaultItem> vaults = [];

  static const int epochDurationSec = 15 * 60;
  int remainingEpochSeconds = epochDurationSec;
  bool isPauseTimerRunning = false;
  bool listenerActive = false;
  String? connectedSeedPeer;
  DateTime? _screenOffTimestamp;

  Timer? _countdownTimer;
  Timer? _p2pPollTimer;
  StreamSubscription<dynamic>? _screenSub;

  AfkAppState({required this.walletAddress, this.bridge}) {
    _load();
    _initAndroidScreenSensor();
    if (bridge != null) {
      listenerActive = bridge!.startMobileListener(port: 9005);
      connectedSeedPeer = bridge!.autoConnectDnsSeeds(walletAddress);
      _p2pPollTimer = Timer.periodic(const Duration(seconds: 2), (t) {
        _checkIncomingTransactions();
      });
    }
  }

  void _initAndroidScreenSensor() {
    if (!Platform.isAndroid) return;
    try {
      _screenSub = _screenChannel.receiveBroadcastStream().listen((event) {
        final action = event?.toString() ?? '';
        if (action == 'SCREEN_OFF') {
          _screenOffTimestamp = DateTime.now();
          if (!isPauseTimerRunning) {
            togglePauseTimer();
          }
        } else if (action == 'SCREEN_ON' || action == 'USER_PRESENT') {
          if (_screenOffTimestamp != null) {
            final elapsedSec = DateTime.now().difference(_screenOffTimestamp!).inSeconds;
            _screenOffTimestamp = null;
            final completedBlocks = elapsedSec ~/ epochDurationSec;
            for (int i = 0; i < completedBlocks; i++) {
              completeEpochNow();
            }
            if (isPauseTimerRunning) {
              togglePauseTimer();
            }
          }
        }
      });
    } catch (e) {
      return;
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _p2pPollTimer?.cancel();
    _screenSub?.cancel();
    super.dispose();
  }

  String get userRankTitle {
    final hours = (totalOfflineEpochs * 15) ~/ 60;
    if (hours >= 100) return 'Zeit-Meister';
    if (hours >= 40) return 'Offline-Profi';
    if (hours >= 15) return 'Fokus-Entdecker';
    return 'Bildschirm-Starter';
  }

  String get nextRankHint {
    final hours = (totalOfflineEpochs * 15) ~/ 60;
    if (hours >= 100) return 'Maximaler Rang erreicht!';
    if (hours >= 40) return 'Noch ${100 - hours} Std. bis Zeit-Meister';
    if (hours >= 15) return 'Noch ${40 - hours} Std. bis Offline-Profi';
    return 'Noch ${15 - hours} Std. bis Fokus-Entdecker';
  }

  void startAfkTable() {
    final code = 1000 + Random().nextInt(9000);
    activeTableCode = 'AFK-TISCH-$code';
    tableParticipants = 2;
    buddySessionActive = true;
    _save();
    notifyListeners();
  }

  void addTableGuest() {
    if (activeTableCode == null) return;
    tableParticipants += 1;
    _save();
    notifyListeners();
  }

  void closeAfkTable() {
    activeTableCode = null;
    tableParticipants = 1;
    _save();
    notifyListeners();
  }

  String triggerTablePhonePeek() {
    if (streakShields > 0) {
      streakShields -= 1;
      _save();
      notifyListeners();
      return 'Streak-Schild hat euren Tisch-Bonus (+0,2x) gerettet!';
    }
    buddySessionActive = false;
    activeTableCode = null;
    tableParticipants = 1;
    offlineEpochs = (offlineEpochs ~/ 2).max(0);
    _save();
    notifyListeners();
    return 'Tisch-Session unterbrochen! Gruppen-Bonus verloren.';
  }

  void selectRitual(String name) {
    activeRitualName = name;
    _save();
    notifyListeners();
  }

  void completeActiveRitual() {
    completedRituals += 1;
    offlineEpochs += 2;
    todayOfflineEpochs += 2;
    unspentLazyClaims += 2;
    if (todayOfflineEpochs >= 8 && todayOfflineEpochs - 2 < 8 && qualifiedDaysThisMonth < 30) {
      qualifiedDaysThisMonth += 1;
    }
    _save();
    notifyListeners();
  }

  File _stateFile() {
    final suffix = walletAddress.length >= 12
        ? walletAddress.substring(0, 12)
        : walletAddress;
    final home = Platform.environment['HOME'];
    if (home != null && Directory(home).existsSync()) {
      return File('$home/.afk_state_$suffix.json');
    }
    return File('${Directory.systemTemp.path}/afk_state_$suffix.json');
  }

  String _nowFormatted() {
    final now = DateTime.now();
    final d = now.day.toString().padLeft(2, '0');
    final m = now.month.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
final min = now.minute.toString().padLeft(2, '0');
return '$d.$m.${now.year} $h:$min';
}
String _unlockDateFormatted(int months) {
final future = DateTime.now().add(Duration(days: months * 30));
final d = future.day.toString().padLeft(2, '0');
final m = future.month.toString().padLeft(2, '0');
return '$d.$m.${future.year}';
}
void _checkIncomingTransactions() {
if (bridge == null) return;
final incomingList = bridge!.pollIncomingTransactions(walletAddress);
if (incomingList.isEmpty) return;
for (final item in incomingList) {
final kind = (item['kind'] as String?) ?? 'tx';
final amount = (item['amount_time'] as num?)?.toDouble() ?? 0.0;
final sender = (item['sender'] as String?) ?? 'Unbekannt';
if (amount <= 0) continue;
liquidTime += amount;
if (kind == 'block_win' || kind == 'block_share') {
totalTimeEarned += amount;
totalOfflineEpochs += 1;
history.insert(
0,
TxRecord(
type: 'claim',
title: kind == 'block_win'
? 'VRF-Hauptgewinn (Block-Sync)'
: 'Epochen-Anteil (Block-Sync)',
subtitle: 'P2P-Block: $sender',
amount: amount,
isIncoming: true,
timestamp: _nowFormatted(),
),
);
} else {
final shortSender = sender.length > 16
? '${sender.substring(0, 12)}...${sender.substring(sender.length - 4)}'
: sender;
history.insert(
0,
TxRecord(
type: 'receive',
title: 'P2P-Zahlungseingang',
subtitle: 'Von: $shortSender',
amount: amount,
isIncoming: true,
timestamp: _nowFormatted(),
),
);
}
}
_save();
notifyListeners();
}
void togglePauseTimer() {
if (isPauseTimerRunning) {
_countdownTimer?.cancel();
isPauseTimerRunning = false;
notifyListeners();
} else {
isPauseTimerRunning = true;
_countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
if (remainingEpochSeconds > 1) {
remainingEpochSeconds -= 1;
notifyListeners();
} else {
completeEpochNow();
}
});
notifyListeners();
}
}
void completeEpochNow() {
remainingEpochSeconds = epochDurationSec;
offlineEpochs += 1;
unspentLazyClaims += 1;
todayOfflineEpochs += 1;
if (todayOfflineEpochs == 8 && qualifiedDaysThisMonth < 30) {
qualifiedDaysThisMonth += 1;
if (qualifiedDaysThisMonth % 7 == 0) {
streakShields += 1;
}
}
_save();
notifyListeners();
}
void useStreakShield() {
if (streakShields <= 0) return;
streakShields -= 1;
_save();
notifyListeners();
}
void _load() {
try {
final file = _stateFile();
if (!file.existsSync()) return;
final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
liquidTime = (data['liquidTime'] as num?)?.toDouble() ?? 0.0;
lockedTime = (data['lockedTime'] as num?)?.toDouble() ?? 0.0;
activeVaults = (data['activeVaults'] as num?)?.toInt() ?? 0;
nonce = (data['nonce'] as num?)?.toInt() ?? 1;
offlineEpochs = (data['offlineEpochs'] as num?)?.toInt() ?? 0;
totalOfflineEpochs = (data['totalOfflineEpochs'] as num?)?.toInt() ?? 0;
totalTimeEarned = (data['totalTimeEarned'] as num?)?.toDouble() ?? 0.0;
unspentLazyClaims = (data['unspentLazyClaims'] as num?)?.toInt() ?? 0;
buddySessionActive = (data['buddySessionActive'] as bool?) ?? false;
todayOfflineEpochs = (data['todayOfflineEpochs'] as num?)?.toInt() ?? 0;
qualifiedDaysThisMonth = (data['qualifiedDaysThisMonth'] as num?)?.toInt() ?? 0;
streakShields = (data['streakShields'] as num?)?.toInt() ?? 0;
activeTableCode = data['activeTableCode'] as String?;
tableParticipants = (data['tableParticipants'] as num?)?.toInt() ?? 1;
activeRitualName = (data['activeRitualName'] as String?) ?? 'Digitaler Feierabend (21:00 – 07:00)';
completedRituals = (data['completedRituals'] as num?)?.toInt() ?? 0;
final rawList = data['history'] as List?;
if (rawList != null) {
history = rawList
.map((e) => TxRecord.fromJson(e as Map<String, dynamic>))
.toList();
}
final rawVaults = data['vaults'] as List?;
if (rawVaults != null) {
vaults = rawVaults
.map((e) => VaultItem.fromJson(e as Map<String, dynamic>))
.toList();
}
} catch (e) {
return;
}
}
void _save() {
try {
final data = {
'liquidTime': liquidTime,
'lockedTime': lockedTime,
'activeVaults': activeVaults,
'nonce': nonce,
'offlineEpochs': offlineEpochs,
'totalOfflineEpochs': totalOfflineEpochs,
'totalTimeEarned': totalTimeEarned,
'unspentLazyClaims': unspentLazyClaims,
'buddySessionActive': buddySessionActive,
'todayOfflineEpochs': todayOfflineEpochs,
'qualifiedDaysThisMonth': qualifiedDaysThisMonth,
'streakShields': streakShields,
'activeTableCode': activeTableCode,
'tableParticipants': tableParticipants,
'activeRitualName': activeRitualName,
'completedRituals': completedRituals,
'history': history.map((e) => e.toJson()).toList(),
'vaults': vaults.map((e) => e.toJson()).toList(),
};
_stateFile().writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
} catch (e) {
return;
}
}
void spendTime(double amount, {String receiver = '', bool liveP2p = false}) {
liquidTime = (liquidTime - amount).clamp(0.0, double.infinity);
nonce += 1;
pool24hEstimate += amount * 0.0001;
pool30dEstimate += amount * 0.0004;
final shortAddr = receiver.length > 16
? '${receiver.substring(0, 12)}...${receiver.substring(receiver.length - 4)}'
: receiver;
history.insert(
0,
TxRecord(
type: 'send',
title: liveP2p ? 'P2P-Transfer gesendet' : 'Transfer (lokal verbucht)',
subtitle: 'An: $shortAddr',
amount: amount,
isIncoming: false,
timestamp: _nowFormatted(),
),
);
_save();
notifyListeners();
}
void lockInVault(double amount, {int months = 6, int epochs = 17280}) {
if (liquidTime < amount) return;
liquidTime -= amount;
lockedTime += amount;
activeVaults += 1;
final unlockDate = _unlockDateFormatted(months);
vaults.insert(
0,
VaultItem(
id: 'Tresor #$activeVaults',
amount: amount,
months: months,
epochs: epochs,
unlockDate: unlockDate,
),
);
history.insert(
0,
TxRecord(
type: 'vault',
title: 'Time-Lock-Tresor ($months Monate)',
subtitle: 'Freigabe am $unlockDate ($epochs Epochen)',
amount: amount,
isIncoming: false,
timestamp: _nowFormatted(),
),
);
_save();
notifyListeners();
}
void setBuddySession(bool active) {
buddySessionActive = active;
_save();
notifyListeners();
}
void claimLazyEpochs() {
if (unspentLazyClaims <= 0) return;
final claimedEpochs = unspentLazyClaims;
final eval = bridge != null
? bridge!.evaluateLazyClaims(
walletAddress: walletAddress,
claimCount: claimedEpochs,
streakEpochs: offlineEpochs,
buddyActive: buddySessionActive,
)
: {
'total_time': claimedEpochs * 0.16,
'main_wins': claimedEpochs ~/ 2,
'standby_shares': claimedEpochs - (claimedEpochs ~/ 2),
};
final reward = (eval['total_time'] as num?)?.toDouble() ?? 0.0;
final mainWins = (eval['main_wins'] as num?)?.toInt() ?? 0;
final standbyShares = (eval['standby_shares'] as num?)?.toInt() ?? 0;
totalOfflineEpochs += claimedEpochs;
totalTimeEarned += reward;
liquidTime += reward;
unspentLazyClaims = 0;
history.insert(
0,
TxRecord(
type: 'claim',
title: 'VRF-Lazy-Claim ($claimedEpochs Epochen)',
subtitle: '$mainWins× Hauptgewinn (0,32) | $standbyShares× Standby-Anteil',
amount: reward,
isIncoming: true,
timestamp: _nowFormatted(),
),
);
_save();
notifyListeners();
}
}
extension _IntMaxExt on int {
int max(int other) => this > other ? this : other;
}
