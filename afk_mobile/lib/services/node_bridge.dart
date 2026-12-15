import 'dart:ffi' as ffi;
import 'dart:io';
import 'package:ffi/ffi.dart';

typedef _EvalTierNative = ffi.Uint8 Function(ffi.Uint32, ffi.Uint32, ffi.Uint32);
typedef _EvalTierDart = int Function(int, int, int);

typedef _GenAddrNative = ffi.Pointer<Utf8> Function();
typedef _GenAddrDart = ffi.Pointer<Utf8> Function();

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

class AfkNodeBridge {
  late final ffi.DynamicLibrary? _lib;
  late final _EvalTierDart? _evalTier;
  late final _GenAddrDart? _genAddr;
  late final _FreeStrDart? _freeStr;
  late final _CalcRecvDart? _calcRecv;
  late final _VaultEpochsDart? _vaultEpochs;
  late final _P2pSendTxDart? _p2pSendTx;
  late final _P2pHandshakeDart? _p2pHandshake;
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
        _evalTier = _lib!
            .lookup<ffi.NativeFunction<_EvalTierNative>>('afk_evaluate_tier_ffi')
            .asFunction();
        _genAddr = _lib!
            .lookup<ffi.NativeFunction<_GenAddrNative>>('afk_generate_wallet_address_ffi')
            .asFunction();
        _freeStr = _lib!
            .lookup<ffi.NativeFunction<_FreeStrNative>>('afk_free_string_ffi')
            .asFunction();
        _calcRecv = _lib!
            .lookup<ffi.NativeFunction<_CalcRecvNative>>('afk_calc_receiver_micro_ffi')
            .asFunction();
        _vaultEpochs = _lib!
            .lookup<ffi.NativeFunction<_VaultEpochsNative>>('afk_vault_epochs_ffi')
            .asFunction();
        _p2pSendTx = _lib!
            .lookup<ffi.NativeFunction<_P2pSendTxNative>>('afk_p2p_send_tx_ffi')
            .asFunction();
        _p2pHandshake = _lib!
            .lookup<ffi.NativeFunction<_P2pHandshakeNative>>('afk_p2p_handshake_ffi')
            .asFunction();
        rustCoreConnected = true;
      }
    } catch (_) {
      _lib = null;
      rustCoreConnected = false;
    }
  }

  String generateRustWalletAddress() {
    if (_genAddr != null && _freeStr != null) {
      final ptr = _genAddr!();
      final addr = ptr.toDartString();
      _freeStr!(ptr);
      return addr;
    }
    return 'afk1_fallback_offline_wallet';
  }

  int getVaultDurationEpochs(int months) {
    if (_vaultEpochs != null) return _vaultEpochs!(months);
    return months * 2880;
  }

  int evaluateChallengeTier({required int days1h, required int days2h, required int days4h}) {
    if (_evalTier != null) return _evalTier!(days1h, days2h, days4h);
    if (days4h >= 25) return 3;
    if (days2h >= 20) return 2;
    if (days1h >= 15) return 1;
    return 0;
  }

  bool connectToPeerNode(String peerAddr, String walletAddr) {
    if (_p2pHandshake == null) return false;
    final pAddr = peerAddr.toNativeUtf8();
    final wAddr = walletAddr.toNativeUtf8();
    final ok = _p2pHandshake!(pAddr, wAddr);
    calloc.free(pAddr);
    calloc.free(wAddr);
    return ok;
  }

  bool sendTimeViaP2p({
    required String peerAddr,
    required String sender,
    required String receiver,
    required double amountTime,
    required int nonce,
  }) {
    if (_p2pSendTx == null) return false;
    final pAddr = peerAddr.toNativeUtf8();
    final sAddr = sender.toNativeUtf8();
    final rAddr = receiver.toNativeUtf8();
    final amountMicro = (amountTime * 100000000).round();
    final ok = _p2pSendTx!(pAddr, sAddr, rAddr, amountMicro, nonce);
    calloc.free(pAddr);
    calloc.free(sAddr);
    calloc.free(rAddr);
    return ok;
  }

  Map<String, double> previewTransferFees(double amountTime) {
    final amountMicro = (amountTime * 100000000).round();
    final receiverMicro = _calcRecv != null
        ? _calcRecv!(amountMicro, 1, true)
        : (amountMicro * 9990) ~/ 10000;
    final receiver = receiverMicro / 100000000.0;
    return {
      'receiver': receiver,
      'creator': amountTime * 0.0005,
      'dailyBonus': amountTime * 0.0001,
      'monthlyBonus': amountTime * 0.0004,
    };
  }
}
