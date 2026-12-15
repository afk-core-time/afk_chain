import 'dart:ffi' as ffi;
import 'dart:io';

typedef _EvalTierNative = ffi.Uint8 Function(ffi.Uint32, ffi.Uint32, ffi.Uint32);
typedef _EvalTierDart = int Function(int, int, int);

/// FFI-Brücke zwischen Flutter-Oberfläche und dem AFK Rust-Core (afk_chain)
class AfkNodeBridge {
  late final ffi.DynamicLibrary? _lib;
  late final _EvalTierDart? _evalTier;

  AfkNodeBridge() {
    try {
      if (Platform.isAndroid || Platform.isLinux) {
        _lib = ffi.DynamicLibrary.open('libafk_chain.so');
      } else if (Platform.isIOS) {
        _lib = ffi.DynamicLibrary.process();
      } else {
        _lib = null;
      }
      _evalTier = _lib
          ?.lookup<ffi.NativeFunction<_EvalTierNative>>('afk_evaluate_tier_ffi')
          .asFunction();
    } catch (_) {
      _lib = null;
      _evalTier = null;
    }
  }

  /// Ermittelt die erreichte Kassen-Bonusstufe über den nativen Rust-Kern (0=Keine, 1=Bronze, 2=Silber, 3=Gold)
  int evaluateChallengeTier({
    required int days1h,
    required int days2h,
    required int days4h,
  }) {
    if (_evalTier != null) {
      return _evalTier!(days1h, days2h, days4h);
    }
    if (days4h >= 25) return 3;
    if (days2h >= 20) return 2;
    if (days1h >= 15) return 1;
    return 0;
  }

  /// Berechnet die 0,10 % Mikrogebühr (99,90 % Empfänger, 0,05 % Creator, 0,01 % 24h, 0,04 % 30d)
  Map<String, double> previewTransferFees(double amountTime, {bool isFullnode = true, bool postYear20 = false}) {
    final creator = amountTime * 0.0005;
    final daily = amountTime * 0.0001;
    final monthly = amountTime * 0.0004;
    final lightSurcharge = (!isFullnode && postYear20) ? amountTime * 0.0015 : 0.0;
    final receiver = amountTime - (creator + daily + monthly + lightSurcharge);
    return {
      'receiver': receiver,
      'creator': creator,
      'dailyBonus': daily,
      'monthlyBonus': monthly,
      'lightSurcharge': lightSurcharge,
    };
  }
}
