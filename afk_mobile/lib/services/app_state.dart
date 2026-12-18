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

  static const MethodChannel _widgetChannel = MethodChannel('afk_chain/widget');

  double activeTableStakeTime = 5.0;
  int activeTableDurationEpochs = 8;
  List<String> tableBeneficiaries = [];
  String? lastPenaltyTxJson;

  String leagueNickname = 'AFK-Pionier';
  List<Map<String, dynamic>> leagueEntries = [];

  bool nodeMinerRunning = false;
  int nodeDifficultyBits = 18;
  int nodeBlocksMined = 0;
  int nodeTotalHashes = 0;
  int _lastHashSample = 0;
  double nodeHashrateKhs = 0.0;
  double nodeCurrentRewardTime = 26.425806;
  int nodeNextSlotSeconds = 0;
  String nodeLastBlockHash = '';
  List<Map<String, dynamic>> recentMinedBlocks = [];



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
      _bootstrapFromGitHubPeers();
      _p2pPollTimer = Timer.periodic(const Duration(seconds: 2), (t) {
        _checkIncomingTransactions();
        _pollNodeMinerStats();
        if (t.tick % 15 == 0 && (connectedSeedPeer == null || connectedSeedPeer!.isEmpty)) {
          reconnectP2pMesh();
        }
      });
    }
  }



  static const String defaultPeersJsonUrl =
      String.fromEnvironment('AFK_PEERS_URL', defaultValue: 'https://raw.githubusercontent.com/afk-core-time/afk_chain/master/peers.json');

  Future<void> _bootstrapFromGitHubPeers() async {
    if (bridge == null) return;
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
      final req = await client.getUrl(Uri.parse(defaultPeersJsonUrl));
      final res = await req.close().timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic> && decoded['peers'] is List) {
          for (final item in (decoded['peers'] as List)) {
            if (item is Map<String, dynamic>) {
              final addr = (item['multiaddr'] ?? '').toString().trim();
              if (addr.isNotEmpty) {
                final ok = bridge!.connectToPeerNode(addr, walletAddress);
                if (ok) {
                  connectedSeedPeer = addr;
                  notifyListeners();
                  break;
                }
              }
            }
          }
        }
      }
      client.close(force: true);
    } catch (_) {
      // Offline-First: Fehler beim Abruf blockieren niemals die App
    }
  }

  void reconnectP2pMesh() {
    if (bridge == null) return;
    if (!listenerActive) {
      listenerActive = bridge!.startMobileListener(port: 9005);
    }
    connectedSeedPeer = bridge!.autoConnectDnsSeeds(walletAddress);
    _bootstrapFromGitHubPeers();
    notifyListeners();
  }

  void toggleNodeMiner(bool enable) {
    if (bridge == null) return;
    if (enable) {
      nodeMinerRunning = bridge!.startBackgroundMiner(
        minerAddress: walletAddress,
        difficultyBits: nodeDifficultyBits,
      );
    } else {
      bridge!.stopBackgroundMiner();
      nodeMinerRunning = false;
      nodeHashrateKhs = 0.0;
    }
    notifyListeners();
  }

  void setNodeDifficulty(int bits) {
    nodeDifficultyBits = bits.clamp(12, 22);
    if (nodeMinerRunning && bridge != null) {
      bridge!.stopBackgroundMiner();
      bridge!.startBackgroundMiner(
        minerAddress: walletAddress,
        difficultyBits: nodeDifficultyBits,
      );
    }
    notifyListeners();
  }

  void _pollNodeMinerStats() {
    if (bridge == null) return;
    final data = bridge!.getMinerStats();
    if (data == null) return;
    final stats = data['stats'];
    if (stats is Map<String, dynamic>) {
      nodeMinerRunning = (stats['running'] as bool?) ?? false;
      final newBlocks = (stats['blocks_mined'] as num?)?.toInt() ?? 0;
      final newHashes = (stats['total_hashes'] as num?)?.toInt() ?? 0;
      nodeLastBlockHash = (stats['last_block_hash'] as String?) ?? '';
      nodeCurrentRewardTime = ((stats['current_reward_micro'] as num?)?.toDouble() ?? 26425806.0) / 1000000.0;
      nodeNextSlotSeconds = (stats['seconds_until_next_slot'] as num?)?.toInt() ?? 0;

      final deltaHashes = (newHashes - _lastHashSample).clamp(0, 1000000000);
      _lastHashSample = newHashes;
      nodeTotalHashes = newHashes;
      nodeHashrateKhs = nodeMinerRunning ? (deltaHashes / 2.0) / 1000.0 : 0.0;

      if (newBlocks > nodeBlocksMined) {
        final diffBlocks = newBlocks - nodeBlocksMined;
        nodeBlocksMined = newBlocks;
        final rewardPerBlock = nodeCurrentRewardTime;
        final totalReward = diffBlocks * rewardPerBlock;
        liquidTime += totalReward;
        history.insert(
          0,
          TxRecord(
            type: 'pow_mine',
            title: 'Node PoW-Micro-Block #$newBlocks',
            subtitle: 'Difficulty $nodeDifficultyBits-Bit · Mesh-Relay versiegelt',
            amount: totalReward,
            isIncoming: true,
            timestamp: DateTime.now().toIso8601String().substring(0, 16).replaceFirst('T', ' '),
          ),
        );
        _save();
      }
    }
    final blocks = data['recent_blocks'];
    if (blocks is List) {
      recentMinedBlocks = blocks.whereType<Map<String, dynamic>>().toList();
    }
    if (nodeMinerRunning) {
      notifyListeners();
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
        } else if (action == 'USER_PRESENT') {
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
}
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

  Future<void> syncAndroidWidget() async {
    if (!Platform.isAndroid) return;
    try {
      final savedMinutes = totalOfflineEpochs * 15;
      final streakMult = buddySessionActive ? 1.5 : (qualifiedDaysThisMonth >= 7 ? 1.25 : 1.0);
      await _widgetChannel.invokeMethod('syncWidget', {
        'savedMinutes': savedMinutes,
        'streakMultiplier': streakMult,
        'openEpochs': offlineEpochs,
        'isStandby': isPauseTimerRunning || _screenOffTimestamp != null,
      });
    } catch (_) {}
  }

  String currentWeekId() {
    final now = DateTime.now().toUtc();
    final dayOfYear = now.difference(DateTime.utc(now.year, 1, 1)).inDays + 1;
    final week = ((dayOfYear - now.weekday + 10) / 7).floor().clamp(1, 53);
    return '${now.year}-W${week.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic>? createOrJoinStakeTable({
    required double stakeTime,
    required int durationEpochs,
    String? existingTableJson,
  }) {
    if (existingTableJson != null && existingTableJson.trim().isNotEmpty) {
      try {
        final parsed = jsonDecode(existingTableJson.trim());
        if (parsed is Map<String, dynamic> && parsed['table_id'] != null) {
          activeTableCode = parsed['table_id'].toString();
          activeTableStakeTime = ((parsed['stake_micro'] as num?)?.toDouble() ?? (stakeTime * 1000000)) / 1000000.0;
          activeTableDurationEpochs = (parsed['duration_epochs'] as num?)?.toInt() ?? durationEpochs;
          final host = parsed['host_address']?.toString();
          if (host != null && host.isNotEmpty && host != walletAddress && !tableBeneficiaries.contains(host)) {
            tableBeneficiaries.add(host);
          }
          tableParticipants = tableBeneficiaries.length + 1;
          notifyListeners();
          return parsed;
        }
      } catch (_) {}
    }

    final session = bridge?.createStakeTable(
      hostAddress: walletAddress,
      stakeTime: stakeTime,
      durationEpochs: durationEpochs,
    );
    if (session != null) {
      activeTableCode = session['table_id']?.toString();
      activeTableStakeTime = stakeTime;
      activeTableDurationEpochs = durationEpochs;
      tableParticipants = tableBeneficiaries.length + 1;
      notifyListeners();
    }
    return session;
  }

  void addTableFriendAddress(String addr) {
    final clean = addr.trim();
    if (clean.isEmpty || clean == walletAddress || tableBeneficiaries.contains(clean)) return;
    tableBeneficiaries.add(clean);
    tableParticipants = tableBeneficiaries.length + 1;
    notifyListeners();
  }

  void leaveStakeTable() {
    activeTableCode = null;
    tableBeneficiaries.clear();
    tableParticipants = 1;
    lastPenaltyTxJson = null;
    notifyListeners();
  }

  Map<String, dynamic>? triggerTablePenalty(String mnemonic) {
    final tableId = activeTableCode;
    if (tableId == null) return null;
    final recipients = tableBeneficiaries.isNotEmpty
        ? tableBeneficiaries
        : ['afk1c4829a5615124c1f8702615fccdb97cd41f61fd5'];
    final tx = bridge?.signTablePenalty(
      mnemonic: mnemonic,
      tableId: tableId,
      stakeTime: activeTableStakeTime,
      beneficiaries: recipients,
    );
    if (tx != null) {
      lastPenaltyTxJson = const JsonEncoder.withIndent('  ').convert(tx);
      if (liquidTime >= activeTableStakeTime) {
        liquidTime -= activeTableStakeTime;
      }
      history.insert(
        0,
        TxRecord(
          type: 'penalty',
          title: 'Einsatz-Tisch Penalty ($tableId)',
          subtitle: 'Aufgeteilt an ${recipients.length} Mitspieler',
          amount: activeTableStakeTime,
          isIncoming: false,
          timestamp: DateTime.now().toIso8601String().substring(0, 16).replaceFirst('T', ' '),
        ),
      );
      notifyListeners();
    }
    return tx;
  }

  Map<String, dynamic>? publishMyWeeklyScore(String mnemonic, String nickname) {
    leagueNickname = nickname.trim().isEmpty ? 'AFK-Pionier' : nickname.trim();
    final proof = bridge?.signWeeklyScore(
      mnemonic: mnemonic,
      weekId: currentWeekId(),
      nickname: leagueNickname,
      offlineEpochs: totalOfflineEpochs,
    );
    if (proof != null) {
      _upsertLeagueEntry(proof, verified: true);
      notifyListeners();
    }
    return proof;
  }

  bool importAndVerifyFriendScore(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson.trim());
      if (decoded is! Map<String, dynamic>) return false;
      final isValid = bridge?.verifyWeeklyScore(rawJson.trim()) ?? false;
      if (!isValid) return false;
      _upsertLeagueEntry(decoded, verified: true);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _upsertLeagueEntry(Map<String, dynamic> proof, {required bool verified}) {
    final addr = proof['address']?.toString() ?? '';
    final week = proof['week_id']?.toString() ?? currentWeekId();
    leagueEntries.removeWhere((e) => e['address'] == addr && e['week_id'] == week);
    leagueEntries.add({
      ...proof,
      'verified': verified,
    });
    leagueEntries.sort((a, b) {
      final ea = (a['offline_epochs'] as num?)?.toInt() ?? 0;
      final eb = (b['offline_epochs'] as num?)?.toInt() ?? 0;
      return eb.compareTo(ea);
    });
  }
}

extension _IntMaxExt on int {
int max(int other) => this > other ? this : other;
}
