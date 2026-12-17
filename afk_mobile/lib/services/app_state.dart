import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'node_bridge.dart';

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
  final String walletAddress;
  final AfkNodeBridge? bridge;

  double liquidTime = 100.0;
  double lockedTime = 0.0;
  int activeVaults = 0;
  int nonce = 1;

  int offlineEpochs = 16;
  int totalOfflineEpochs = 118;
  double totalTimeEarned = 100.0;
  int unspentLazyClaims = 14;
  bool buddySessionActive = true;
  List<TxRecord> history = [];

  static const int epochDurationSec = 15 * 60;
  int remainingEpochSeconds = epochDurationSec;
  bool isPauseTimerRunning = false;
  bool listenerActive = false;

  Timer? _countdownTimer;
  Timer? _p2pPollTimer;

  AfkAppState({required this.walletAddress, this.bridge}) {
    _load();
    if (bridge != null) {
      listenerActive = bridge!.startMobileListener(port: 9005);
      _p2pPollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        _checkIncomingTransactions();
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _p2pPollTimer?.cancel();
    super.dispose();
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

  void _checkIncomingTransactions() {
    if (bridge == null) return;
    final incomingList = bridge!.pollIncomingTransactions(walletAddress);
    if (incomingList.isEmpty) return;

    for (final item in incomingList) {
      final amount = (item['amount_time'] as num?)?.toDouble() ?? 0.0;
      final sender = (item['sender'] as String?) ?? 'Unbekannt';
      if (amount <= 0) continue;

      liquidTime += amount;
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
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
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
    _save();
    notifyListeners();
  }

  void _load() {
    try {
      final file = _stateFile();
      if (!file.existsSync()) return;
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      liquidTime = (data['liquidTime'] as num?)?.toDouble() ?? 100.0;
      lockedTime = (data['lockedTime'] as num?)?.toDouble() ?? 0.0;
      activeVaults = (data['activeVaults'] as num?)?.toInt() ?? 0;
      nonce = (data['nonce'] as num?)?.toInt() ?? 1;
      offlineEpochs = (data['offlineEpochs'] as num?)?.toInt() ?? 16;
      totalOfflineEpochs = (data['totalOfflineEpochs'] as num?)?.toInt() ?? 118;
      totalTimeEarned = (data['totalTimeEarned'] as num?)?.toDouble() ?? 100.0;
      unspentLazyClaims = (data['unspentLazyClaims'] as num?)?.toInt() ?? 14;
      buddySessionActive = (data['buddySessionActive'] as bool?) ?? true;
      final rawList = data['history'] as List<dynamic>?;
      if (rawList != null) {
        history = rawList
            .map((e) => TxRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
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
        'history': history.map((e) => e.toJson()).toList(),
      };
      _stateFile().writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
    } catch (_) {}
  }

  void spendTime(double amount, {String receiver = '', bool liveP2p = false}) {
    liquidTime = (liquidTime - amount).clamp(0.0, double.infinity);
    nonce += 1;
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

  void lockInVault(double amount, {int months = 6}) {
    if (liquidTime < amount) return;
    liquidTime -= amount;
    lockedTime += amount;
    activeVaults += 1;
    history.insert(
      0,
      TxRecord(
        type: 'vault',
        title: 'Time-Lock-Tresor ($months Monate)',
        subtitle: 'Gesperrt im Spar-Tresor #$activeVaults',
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
    final reward = claimedEpochs * 0.32;
    totalOfflineEpochs += claimedEpochs;
    totalTimeEarned += reward;
    liquidTime += reward;
    unspentLazyClaims = 0;
    history.insert(
      0,
      TxRecord(
        type: 'claim',
        title: 'Standby-Belohnung (Lazy-Claim)',
        subtitle: '$claimedEpochs Offline-Epochen (${claimedEpochs * 15} Min.)',
        amount: reward,
        isIncoming: true,
        timestamp: _nowFormatted(),
      ),
    );
    _save();
    notifyListeners();
  }
}
