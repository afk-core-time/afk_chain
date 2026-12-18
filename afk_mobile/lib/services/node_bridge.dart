import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:math';
import 'package:ffi/ffi.dart';

typedef _GenStrNative = ffi.Pointer<Utf8> Function();
typedef _GenStrDart = ffi.Pointer<Utf8> Function();

typedef _OneArgStrNative = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>);
typedef _OneArgStrDart = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>);

typedef _TwoArgStrNative = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);
typedef _TwoArgStrDart = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);

typedef _EvalLazyNative = ffi.Pointer<Utf8> Function(
    ffi.Pointer<Utf8>, ffi.Uint64, ffi.Uint64, ffi.Bool, ffi.Uint64);
typedef _EvalLazyDart = ffi.Pointer<Utf8> Function(
    ffi.Pointer<Utf8>, int, int, bool, int);

typedef _StartListenerNative = ffi.Bool Function(ffi.Uint16);
typedef _StartListenerDart = bool Function(int);

typedef _FreeStrNative = ffi.Void Function(ffi.Pointer<Utf8>);
typedef _FreeStrDart = void Function(ffi.Pointer<Utf8>);

typedef _CalcRecvNative = ffi.Uint64 Function(ffi.Uint64, ffi.Uint64, ffi.Bool);
typedef _CalcRecvDart = int Function(int, int, bool);

typedef _VaultEpochsNative = ffi.Uint64 Function(ffi.Uint8);
typedef _VaultEpochsDart = int Function(int);

typedef _P2pSendTxNative = ffi.Bool Function(
    ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Uint64, ffi.Uint64);
typedef _P2pSendTxDart = bool Function(
    ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, int, int);

typedef _P2pHandshakeNative = ffi.Bool Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);
typedef _P2pHandshakeDart = bool Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>);


typedef _CreateStakeTableNative = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Uint64, ffi.Uint64);
typedef _CreateStakeTableDart = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, int, int);

typedef _SignTablePenaltyNative = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Uint64, ffi.Pointer<Utf8>);
typedef _SignTablePenaltyDart = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, int, ffi.Pointer<Utf8>);

typedef _SignWeeklyScoreNative = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Uint64);
typedef _SignWeeklyScoreDart = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, int);

typedef _VerifyWeeklyScoreNative = ffi.Bool Function(ffi.Pointer<Utf8>);
typedef _VerifyWeeklyScoreDart = bool Function(ffi.Pointer<Utf8>);


typedef _StartMinerNative = ffi.Bool Function(ffi.Pointer<Utf8>, ffi.Uint8);
typedef _StartMinerDart = bool Function(ffi.Pointer<Utf8>, int);

typedef _StopMinerNative = ffi.Bool Function();
typedef _StopMinerDart = bool Function();

class AfkNodeBridge {
  late final ffi.DynamicLibrary? _lib;
  late final _StartListenerDart? _startListener;
  late final _OneArgStrDart? _pollIncoming;
  late final _OneArgStrDart? _autoDnsConnect;
  late final _OneArgStrDart? _genStealth;
  late final _EvalLazyDart? _evalLazyClaims;
  late final _GenStrDart? _genAddr;
  late final _GenStrDart? _genMnemonic;
  late final _OneArgStrDart? _addrFromMnemonic;
  late final _TwoArgStrDart? _encryptWallet;
  late final _TwoArgStrDart? _decryptWallet;
  late final _FreeStrDart? _freeStr;
  late final _CalcRecvDart? _calcRecv;
  late final _VaultEpochsDart? _vaultEpochs;
  late final _P2pSendTxDart? _p2pSendTx;
  late final _P2pHandshakeDart? _p2pHandshake;
  
  late final _CreateStakeTableDart? _createStakeTable;
  late final _SignTablePenaltyDart? _signTablePenalty;
  late final _SignWeeklyScoreDart? _signWeeklyScore;
  late final _VerifyWeeklyScoreDart? _verifyWeeklyScore;
  
  late final _StartMinerDart? _startMiner;
  late final _StopMinerDart? _stopMiner;
  late final _GenStrDart? _getMinerStats;
  bool rustCoreConnected = false;

  AfkNodeBridge() {
    try {
      if (Platform.isLinux) {
        final localPath = '${Directory.current.path}/libafk_chain.so';
        _lib = File(localPath).existsSync()
            ? ffi.DynamicLibrary.open(localPath)
            : ffi.DynamicLibrary.open('libafk_chain.so');
      } else if (Platform.isAndroid) {
        _lib = ffi.DynamicLibrary.open('libafk_chain.so');
      } else if (Platform.isIOS) {
        _lib = ffi.DynamicLibrary.process();
      } else {
        _lib = null;
      }

      if (_lib != null) {
        _startListener = _lib
            .lookup<ffi.NativeFunction<_StartListenerNative>>('afk_start_mobile_listener_ffi')
            .asFunction();
        _pollIncoming = _lib
            .lookup<ffi.NativeFunction<_OneArgStrNative>>('afk_poll_incoming_tx_ffi')
            .asFunction();
        _autoDnsConnect = _lib
            .lookup<ffi.NativeFunction<_OneArgStrNative>>('afk_auto_connect_dns_seeds_ffi')
            .asFunction();
        _genStealth = _lib
            .lookup<ffi.NativeFunction<_OneArgStrNative>>('afk_generate_stealth_address_ffi')
            .asFunction();
        _evalLazyClaims = _lib
            .lookup<ffi.NativeFunction<_EvalLazyNative>>('afk_evaluate_lazy_claims_ffi')
            .asFunction();
        _genAddr = _lib
            .lookup<ffi.NativeFunction<_GenStrNative>>('afk_generate_wallet_address_ffi')
            .asFunction();
        _genMnemonic = _lib
            .lookup<ffi.NativeFunction<_GenStrNative>>('afk_generate_mnemonic_ffi')
            .asFunction();
        _addrFromMnemonic = _lib
            .lookup<ffi.NativeFunction<_OneArgStrNative>>('afk_address_from_mnemonic_ffi')
            .asFunction();
        _encryptWallet = _lib
            .lookup<ffi.NativeFunction<_TwoArgStrNative>>('afk_encrypt_wallet_ffi')
            .asFunction();
        _decryptWallet = _lib
            .lookup<ffi.NativeFunction<_TwoArgStrNative>>('afk_decrypt_wallet_ffi')
            .asFunction();
        _freeStr = _lib
            .lookup<ffi.NativeFunction<_FreeStrNative>>('afk_free_string_ffi')
            .asFunction();
        _calcRecv = _lib
            .lookup<ffi.NativeFunction<_CalcRecvNative>>('afk_calc_receiver_micro_ffi')
            .asFunction();
        _vaultEpochs = _lib
            .lookup<ffi.NativeFunction<_VaultEpochsNative>>('afk_vault_epochs_ffi')
            .asFunction();
        _p2pSendTx = _lib
            .lookup<ffi.NativeFunction<_P2pSendTxNative>>('afk_p2p_send_tx_ffi')
            .asFunction();
        _p2pHandshake = _lib
            .lookup<ffi.NativeFunction<_P2pHandshakeNative>>('afk_p2p_handshake_ffi')
            .asFunction();

        _createStakeTable = _lib
            .lookup<ffi.NativeFunction<_CreateStakeTableNative>>('afk_create_stake_table_ffi')
            .asFunction();
        _signTablePenalty = _lib
            .lookup<ffi.NativeFunction<_SignTablePenaltyNative>>('afk_sign_table_penalty_ffi')
            .asFunction();
        _signWeeklyScore = _lib
            .lookup<ffi.NativeFunction<_SignWeeklyScoreNative>>('afk_sign_weekly_score_ffi')
            .asFunction();
        _verifyWeeklyScore = _lib
            .lookup<ffi.NativeFunction<_VerifyWeeklyScoreNative>>('afk_verify_weekly_score_ffi')
            .asFunction();

        _startMiner = _lib
            .lookup<ffi.NativeFunction<_StartMinerNative>>('afk_start_background_miner_ffi')
            .asFunction();
        _stopMiner = _lib
            .lookup<ffi.NativeFunction<_StopMinerNative>>('afk_stop_background_miner_ffi')
            .asFunction();
        _getMinerStats = _lib
            .lookup<ffi.NativeFunction<_GenStrNative>>('afk_get_miner_stats_ffi')
            .asFunction();


        rustCoreConnected = true;
      }
    } catch (e) {
      _lib = null;
      rustCoreConnected = false;
    }
  }

  String generateStealthAddress(String mnemonic) {
    if (_genStealth != null && _freeStr != null) {
      final mPtr = mnemonic.toNativeUtf8();
      final resPtr = _genStealth(mPtr);
      final addr = resPtr.toDartString();
      calloc.free(mPtr);
      _freeStr(resPtr);
      if (addr.isNotEmpty) return addr;
    }
    final rnd = Random.secure();
    final hexPart = List.generate(32, (i) => rnd.nextInt(16).toRadixString(16)).join();
    return 'stealth_$hexPart';
  }

  String? autoConnectDnsSeeds(String walletAddr) {
    if (_autoDnsConnect == null || _freeStr == null) return null;
    final wPtr = walletAddr.toNativeUtf8();
    final resPtr = _autoDnsConnect(wPtr);
    final connectedPeer = resPtr.toDartString();
    calloc.free(wPtr);
    _freeStr(resPtr);
    return connectedPeer.isEmpty ? null : connectedPeer;
  }

  bool startMobileListener({int port = 9005}) {
    if (_startListener == null) return false;
    return _startListener(port);
  }

  List<Map<String, dynamic>> pollIncomingTransactions(String walletAddress) {
    if (_pollIncoming == null || _freeStr == null) return [];
    final wPtr = walletAddress.toNativeUtf8();
    final resPtr = _pollIncoming(wPtr);
    final raw = resPtr.toDartString();
    calloc.free(wPtr);
    _freeStr(resPtr);
    if (raw.isEmpty || raw == '[]') return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.cast<Map<String, dynamic>>();
  }

  Map<String, dynamic> evaluateLazyClaims({
    required String walletAddress,
    required int claimCount,
    required int streakEpochs,
    required bool buddyActive,
    int activeStandbyCount = 1000,
  }) {
    if (_evalLazyClaims != null && _freeStr != null) {
      final wPtr = walletAddress.toNativeUtf8();
      final resPtr = _evalLazyClaims(
        wPtr,
        claimCount,
        streakEpochs,
        buddyActive,
        activeStandbyCount,
      );
      final raw = resPtr.toDartString();
      calloc.free(wPtr);
      _freeStr(resPtr);
      if (raw.isNotEmpty) {
        return jsonDecode(raw) as Map<String, dynamic>;
      }
    }
    final wins = claimCount ~/ 3;
    final shares = claimCount - wins;
    final total = (wins * 0.32) + (shares * (10.24 / activeStandbyCount));
    return {
      'total_time': total,
      'main_wins': wins,
      'standby_shares': shares,
    };
  }

  String generateRustWalletAddress() {
    if (_genAddr != null && _freeStr != null) {
      final ptr = _genAddr();
      final addr = ptr.toDartString();
      _freeStr(ptr);
      return addr;
    }
    return 'afk1_fallback_offline_wallet';
  }

  String generateBip39Mnemonic() {
    if (_genMnemonic != null && _freeStr != null) {
      final ptr = _genMnemonic();
      final phrase = ptr.toDartString();
      _freeStr(ptr);
      if (phrase.isNotEmpty) return phrase;
    }
    return 'abandon ability able about above absent absorb abstract absurd abuse access accident';
  }

  String? deriveAddressFromMnemonic(String mnemonic) {
    if (_addrFromMnemonic != null && _freeStr != null) {
      final mPtr = mnemonic.toNativeUtf8();
      final resPtr = _addrFromMnemonic(mPtr);
      final addr = resPtr.toDartString();
      calloc.free(mPtr);
      _freeStr(resPtr);
      return addr.isEmpty ? null : addr;
    }
    final words = mnemonic.trim().split(RegExp(r'\s+'));
    if (words.length != 12) return null;
    return 'afk1_offline_${words.first}_${words.last}';
  }

  String? encryptWalletBackup(String mnemonic, String password) {
    if (_encryptWallet != null && _freeStr != null) {
      final mPtr = mnemonic.toNativeUtf8();
      final pPtr = password.toNativeUtf8();
      final resPtr = _encryptWallet(mPtr, pPtr);
      final json = resPtr.toDartString();
      calloc.free(mPtr);
      calloc.free(pPtr);
      _freeStr(resPtr);
      return json.isEmpty ? null : json;
    }
    final addr = deriveAddressFromMnemonic(mnemonic);
    if (addr == null || password.length < 4) return null;
    return jsonEncode({
      'version': 1,
      'kdf': 'Fallback',
      'public_address': addr,
      'fallback_b64': base64Encode(utf8.encode('$password::$mnemonic')),
    });
  }

  Map<String, String>? decryptWalletBackup(String backupJson, String password) {
    if (_decryptWallet != null && _freeStr != null) {
      final bPtr = backupJson.toNativeUtf8();
      final pPtr = password.toNativeUtf8();
      final resPtr = _decryptWallet(bPtr, pPtr);
      final raw = resPtr.toDartString();
      calloc.free(bPtr);
      calloc.free(pPtr);
      _freeStr(resPtr);
      if (raw.isEmpty) return null;
final decoded = jsonDecode(raw) as Map<String, dynamic>;
return {
'address': decoded['address'] as String,
'mnemonic': decoded['mnemonic'] as String,
};
}
try {
final decoded = jsonDecode(backupJson) as Map<String, dynamic>;
if (decoded.containsKey('fallback_b64')) {
final plain = utf8.decode(base64Decode(decoded['fallback_b64'] as String));
if (plain.startsWith('$password::')) {
final phrase = plain.substring(password.length + 2);
return {
'address': decoded['public_address'] as String,
'mnemonic': phrase,
};
}
}
} catch (e) {
return null;
}
return null;
}
int getVaultDurationEpochs(int months) {
if (_vaultEpochs != null) return _vaultEpochs(months);
return months * 2880;
}
bool connectToPeerNode(String peerAddr, String walletAddr) {
if (_p2pHandshake == null) return false;
final pAddr = peerAddr.toNativeUtf8();
final wAddr = walletAddr.toNativeUtf8();
final ok = _p2pHandshake(pAddr, wAddr);
calloc.free(pAddr);
calloc.free(wAddr);
return ok;
}
bool sendTimeViaP2p({
required String peerAddr,
required String mnemonic,
required String receiver,
required double amountTime,
required int nonce,
}) {
if (_p2pSendTx == null) return false;
final pAddr = peerAddr.toNativeUtf8();
final mPtr = mnemonic.toNativeUtf8();
final rAddr = receiver.toNativeUtf8();
final amountMicro = (amountTime * 100000000).round();
final ok = _p2pSendTx(pAddr, mPtr, rAddr, amountMicro, nonce);
calloc.free(pAddr);
calloc.free(mPtr);
calloc.free(rAddr);
return ok;
}
Map<String, double> previewTransferFees(double amountTime) {
final amountMicro = (amountTime * 100000000).round();
final receiverMicro = _calcRecv != null
? _calcRecv(amountMicro, 1, true)
: (amountMicro * 9990) ~/ 10000;
final receiver = receiverMicro / 100000000.0;
return {
'receiver': receiver,
'creator': amountTime * 0.0005,
'dailyBonus': amountTime * 0.0001,
'monthlyBonus': amountTime * 0.0004,
};
}

  Map<String, dynamic>? createStakeTable({
    required String hostAddress,
    required double stakeTime,
    required int durationEpochs,
  }) {
    final stakeMicro = (stakeTime * 1000000).round();
    if (_createStakeTable != null && _freeStr != null) {
      final hostPtr = hostAddress.toNativeUtf8();
      try {
        final resPtr = _createStakeTable(hostPtr, stakeMicro, durationEpochs);
        final jsonStr = resPtr.toDartString();
        _freeStr(resPtr);
        final decoded = jsonDecode(jsonStr);
        if (decoded is Map<String, dynamic> && decoded.isNotEmpty) {
          return decoded;
        }
      } finally {
        calloc.free(hostPtr);
      }
    }
    final rnd = Random.secure();
    final tableId = 'TBL-${List.generate(6, (_) => rnd.nextInt(16).toRadixString(16).toUpperCase()).join()}';
    return {
      'table_id': tableId,
      'host_address': hostAddress,
      'stake_micro': stakeMicro,
      'duration_epochs': durationEpochs,
      'created_at': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    };
  }

  Map<String, dynamic>? signTablePenalty({
    required String mnemonic,
    required String tableId,
    required double stakeTime,
    required List<String> beneficiaries,
  }) {
    final stakeMicro = (stakeTime * 1000000).round();
    if (_signTablePenalty != null && _freeStr != null && mnemonic.isNotEmpty) {
      final mPtr = mnemonic.toNativeUtf8();
      final tPtr = tableId.toNativeUtf8();
      final bPtr = beneficiaries.join(',').toNativeUtf8();
      try {
        final resPtr = _signTablePenalty(mPtr, tPtr, stakeMicro, bPtr);
        final jsonStr = resPtr.toDartString();
        _freeStr(resPtr);
        final decoded = jsonDecode(jsonStr);
        if (decoded is Map<String, dynamic> && decoded.isNotEmpty) {
          return decoded;
        }
      } finally {
        calloc.free(mPtr);
        calloc.free(tPtr);
        calloc.free(bPtr);
      }
    }
    return null;
  }

  Map<String, dynamic>? signWeeklyScore({
    required String mnemonic,
    required String weekId,
    required String nickname,
    required int offlineEpochs,
  }) {
    if (_signWeeklyScore != null && _freeStr != null && mnemonic.isNotEmpty) {
      final mPtr = mnemonic.toNativeUtf8();
      final wPtr = weekId.toNativeUtf8();
      final nPtr = nickname.toNativeUtf8();
      try {
        final resPtr = _signWeeklyScore(mPtr, wPtr, nPtr, offlineEpochs);
        final jsonStr = resPtr.toDartString();
        _freeStr(resPtr);
        final decoded = jsonDecode(jsonStr);
        if (decoded is Map<String, dynamic> && decoded.isNotEmpty) {
          return decoded;
        }
      } finally {
        calloc.free(mPtr);
        calloc.free(wPtr);
        calloc.free(nPtr);
      }
    }
    return null;
  }

  bool verifyWeeklyScore(String proofJson) {
    if (_verifyWeeklyScore != null) {
      final pPtr = proofJson.toNativeUtf8();
      try {
        return _verifyWeeklyScore(pPtr);
      } finally {
        calloc.free(pPtr);
      }
    }
    return false;
  }


  bool startBackgroundMiner({required String minerAddress, int difficultyBits = 18}) {
    if (_startMiner != null) {
      final addrPtr = minerAddress.toNativeUtf8();
      try {
        return _startMiner(addrPtr, difficultyBits);
      } finally {
        calloc.free(addrPtr);
      }
    }
    return false;
  }

  bool stopBackgroundMiner() {
    if (_stopMiner != null) {
      return _stopMiner();
    }
    return false;
  }

  Map<String, dynamic>? getMinerStats() {
    if (_getMinerStats != null && _freeStr != null) {
      final resPtr = _getMinerStats();
      final jsonStr = resPtr.toDartString();
      _freeStr(resPtr);
      final decoded = jsonDecode(jsonStr);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    }
    return null;
  }

}
