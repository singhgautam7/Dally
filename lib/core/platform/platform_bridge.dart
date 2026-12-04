import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Platform channel facade for hardware memory classification and native intents.
abstract final class PlatformBridge {
  static const MethodChannel _channel = MethodChannel('com.grs.dally/platform');

  /// Probes `(totalMb, isLowRamDevice)` on Android, or null when unavailable.
  static Future<(int, bool)?> deviceMemory() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('deviceMemory');
      if (raw == null) return null;
      final totalMb = (raw['totalMb'] as num?)?.toInt();
      final lowRam = raw['lowRam'] as bool? ?? false;
      if (totalMb == null) return null;
      return (totalMb, lowRam);
    } on MissingPluginException {
      return null;
    } catch (e) {
      debugPrint('Dally: deviceMemory probe failed: $e');
      return null;
    }
  }

  /// Launches the Google Play Store listing (falling back to HTTPS).
  static Future<bool> openStore() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _channel.invokeMethod<bool>('openStore') ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Opens an OS share chooser with [text] and optional [subject].
  static Future<bool> shareText(String text, {String? subject}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _channel.invokeMethod<bool>('shareText', <String, dynamic>{
            'text': text,
            'subject': ?subject,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
