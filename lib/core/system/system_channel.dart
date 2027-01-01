import 'package:flutter/services.dart';

/// Small Android helpers that no plugin in use provides.
abstract final class SystemChannel {
  static const _channel = MethodChannel('readzen/system');

  /// Opens Android's text-to-speech settings. Returns false when unavailable.
  static Future<bool> openTtsSettings() async => await _call<bool>('openTtsSettings') ?? false;

  /// Opens a web page in the browser. Returns false when there is none.
  static Future<bool> openLink(String url) async => await _call<bool>('openLink', url) ?? false;

  /// Free bytes in the app's private storage, or null when unknown.
  static Future<int?> freeSpace() => _call<int>('freeSpace');

  /// Offers [text] to the dictionary and translation apps on this phone.
  /// Returns false when there are none.
  static Future<bool> lookUp(String text) async => await _call<bool>('lookUp', text) ?? false;

  /// Opens [text] in the translation app, or offers a choice of apps.
  /// Returns false when there are none.
  static Future<bool> translate(String text) async => await _call<bool>('translate', text) ?? false;

  /// Offers [text] to all apps that accept text. Returns false when there are none.
  static Future<bool> send(String text) async => await _call<bool>('send', text) ?? false;

  static Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
