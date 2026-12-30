import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

@immutable
class TtsVoice {
  const TtsVoice(this.name, this.locale, {this.quality = '', this.speaker});
  final String name;
  final String locale;
  final String quality;

  /// Number of a natural voice; null for the voices of Android.
  final int? speaker;
}

class TtsException implements Exception {
  const TtsException(this.message);
  final String message;
}

/// Speech synthesis that never leaves the device.
abstract class LocalTts {
  /// Installed voices for a language subtag that work without a network.
  Future<List<TtsVoice>> offlineVoices(String language);
  Future<int> maxLength(TtsVoice voice);

  /// Tells what will probably be spoken next, so that it can start at once.
  void prepare(String text, {required TtsVoice voice, double rate = 1});

  /// Speaks [text]. Completes with true at the end and false when stopped.
  /// [onWord] is only called by engines that report progress.
  Future<bool> speak(
    String text, {
    required TtsVoice voice,
    double rate = 1,
    double pitch = 1,
    double volume = 1,
    void Function(int start, int end)? onWord,
  });
  Future<void> stop();
}

/// Reads the plugin's voice list, keeping only installed, offline voices.
List<TtsVoice> filterOfflineVoices(List<Object?> raw, String language) => [
  for (final v in raw.whereType<Map<Object?, Object?>>())
    if (v['network_required'] == '0' && !'${v['features']}'.contains('notInstalled') && _matches('${v['locale']}', language))
      TtsVoice('${v['name']}', '${v['locale']}', quality: '${v['quality'] ?? ''}'),
]..sort((a, b) => a.name.compareTo(b.name));

bool _matches(String locale, String language) {
  final l = locale.toLowerCase().split(RegExp('[-_]')).first;
  const threeLetter = {'eng': 'en', 'nld': 'nl', 'dut': 'nl'};
  return (threeLetter[l] ?? l) == language;
}

/// The natural voices, when added, before the voices of Android.
class AllVoices implements LocalTts {
  AllVoices({required this.natural, required this.android});
  final LocalTts natural;
  final LocalTts android;

  LocalTts _engine(TtsVoice v) => v.speaker == null ? android : natural;

  @override
  Future<List<TtsVoice>> offlineVoices(String language) async {
    final own = await natural.offlineVoices(language);
    try {
      return [...own, ...await android.offlineVoices(language)];
    } catch (_) {
      if (own.isEmpty) rethrow;
      return own; // a phone without Android's speech can still read aloud
    }
  }

  @override
  Future<int> maxLength(TtsVoice voice) => _engine(voice).maxLength(voice);

  @override
  void prepare(String text, {required TtsVoice voice, double rate = 1}) => _engine(voice).prepare(text, voice: voice, rate: rate);

  @override
  Future<bool> speak(
    String text, {
    required TtsVoice voice,
    double rate = 1,
    double pitch = 1,
    double volume = 1,
    void Function(int start, int end)? onWord,
  }) => _engine(voice).speak(text, voice: voice, rate: rate, pitch: pitch, volume: volume, onWord: onWord);

  @override
  Future<void> stop() async {
    await natural.stop();
    await android.stop();
  }
}

class AndroidTts implements LocalTts {
  final _tts = FlutterTts();
  Future<void>? _ready;
  Completer<bool>? _current;
  void Function(int, int)? _onWord;
  String? _spoken;
  TtsVoice? _voice;

  Future<void> _init() => _ready ??= () async {
    await _tts.awaitSpeakCompletion(true);
    _tts.setErrorHandler((_) {
      final c = _current;
      if (c != null && !c.isCompleted) c.completeError(const TtsException('engine'));
    });
    _tts.setProgressHandler((text, start, end, _) {
      // A late callback from a stopped utterance carries that utterance's text.
      if (text == _spoken && start >= 0 && end <= text.length && start < end) _onWord?.call(start, end);
    });
  }();

  @override
  Future<List<TtsVoice>> offlineVoices(String language) async {
    await _init();
    final raw = await _tts.getVoices.timeout(const Duration(seconds: 10), onTimeout: () => throw const TtsException('timeout'));
    return filterOfflineVoices((raw as List?) ?? const [], language);
  }

  @override
  Future<int> maxLength(TtsVoice voice) async => (await _tts.getMaxSpeechInputLength ?? 4000) - 1;

  @override
  void prepare(String text, {required TtsVoice voice, double rate = 1}) {}

  @override
  Future<bool> speak(
    String text, {
    required TtsVoice voice,
    double rate = 1,
    double pitch = 1,
    double volume = 1,
    void Function(int start, int end)? onWord,
  }) async {
    await _init();
    final done = _current = Completer<bool>();
    _onWord = onWord;
    _spoken = text;
    if (_voice?.name != voice.name) {
      if (await _tts.setVoice({'name': voice.name, 'locale': voice.locale}) != 1) throw const TtsException('voice');
      _voice = voice;
    }
    // The plugin maps 0.5 to Android's normal speed.
    await _tts.setSpeechRate(rate * 0.5);
    await _tts.setPitch(pitch);
    await _tts.setVolume(volume);
    unawaited(_start(text, done));
    return done.future;
  }

  Future<void> _start(String text, Completer<bool> done) async {
    // Right after a stop the engine may still report itself as busy.
    for (var attempt = 0; attempt < 10 && !done.isCompleted; attempt++) {
      final Object? result;
      try {
        result = await _tts.speak(text);
      } catch (_) {
        if (!done.isCompleted) done.completeError(const TtsException('engine'));
        return;
      }
      if (done.isCompleted) return;
      if (result == 1) return done.complete(true);
      await Future<void>.delayed(const Duration(milliseconds: 80));
    }
    if (!done.isCompleted) done.completeError(const TtsException('busy'));
  }

  @override
  Future<void> stop() async {
    final c = _current;
    _current = null;
    _onWord = null;
    _spoken = null;
    if (c != null && !c.isCompleted) c.complete(false);
    if (_ready != null) await _tts.stop();
  }
}
