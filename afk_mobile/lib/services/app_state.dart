import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

class AfkAppState extends ChangeNotifier {
  final String walletAddress;
  double liquidTime = 100.0;
  double lockedTime = 0.0;
  int activeVaults = 0;
  int nonce = 1;

  int offlineEpochs = 16;
  int totalOfflineEpochs = 118;
  double totalTimeEarned = 100.0;
  int unspentLazyClaims = 14;
  bool buddySessionActive = true;

  AfkAppState({required this.walletAddress}) {
    _load();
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
      };
      _stateFile().writeAsStringSync(const JsonEncoder.withIndent('  ').convert(data));
    } catch (_) {}
  }

  void spendTime(double amount) {
    liquidTime = (liquidTime - amount).clamp(0.0, double.infinity);
    nonce += 1;
    _save();
    notifyListeners();
  }

  void lockInVault(double amount) {
    if (liquidTime < amount) return;
    liquidTime -= amount;
    lockedTime += amount;
    activeVaults += 1;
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
    final reward = unspentLazyClaims * 0.32;
    totalOfflineEpochs += unspentLazyClaims;
    totalTimeEarned += reward;
    liquidTime += reward;
    unspentLazyClaims = 0;
    _save();
    notifyListeners();
  }
}
