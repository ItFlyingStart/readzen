import 'package:flutter/services.dart';

/// Small Android helpers that no plugin in use provides.
abstract final class SystemChannel {
  static const _channel = MethodChannel('readzen/system');

  /// Opens Android's text-to-speech settings. Returns false when unavailable.
  static Future<bool> openTtsSettings() async => await _call<bool>('openTtsSettings') ?? false;

  /// Free bytes in the app's private storage, or null when unknown.
  static Future<int?> freeSpace() => _call<int>('freeSpace');

  static Future<T?> _call<T>(String method) async {
    try {
      return await _channel.invokeMethod<T>(method);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
