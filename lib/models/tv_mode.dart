import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Detects whether the app is running on Android TV (Leanback / UI_MODE_TYPE_TELEVISION).
class TvMode {
  static const MethodChannel _channel = MethodChannel(
    'org.gchouse.sieve/platform',
  );

  static bool _isTv = false;
  static bool? _debugOverride;
  static String? _deviceName;
  static String? _deviceNameOverride;

  /// True when running on an Android TV device (or overridden in tests).
  static bool get isTv => _debugOverride ?? _isTv;

  /// User-configured device name on Android (e.g., "Living Room TV"), if any.
  static String? get deviceName => _deviceNameOverride ?? _deviceName;

  /// Standard 5% overscan safe-area fraction recommended for Android TV.
  static const double overscanFraction = 0.05;

  /// Queries the Android platform for TV mode and device name.
  static Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _isTv = false;
      _deviceName = null;
      return;
    }
    try {
      final result = await _channel.invokeMethod<bool>('isAndroidTv');
      _isTv = result ?? false;
    } catch (_) {
      _isTv = false;
    }
    try {
      final name = await _channel.invokeMethod<String>('getDeviceName');
      _deviceName = (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : null;
    } catch (_) {
      _deviceName = null;
    }
  }

  /// Overrides [isTv] for widget and unit tests. Pass `null` to clear.
  @visibleForTesting
  static void setDebugOverride(bool? value) {
    _debugOverride = value;
  }

  /// Overrides [deviceName] for widget and unit tests. Pass `null` to clear.
  @visibleForTesting
  static void setDeviceNameOverride(String? value) {
    _deviceNameOverride = value;
  }
}
