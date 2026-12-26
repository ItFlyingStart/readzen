import 'package:flutter/foundation.dart';

/// How the focus lens marks the place in the text.
enum FocusMode { line, window, ruler }

/// Focus lens options, kept for each book.
@immutable
class FocusSettings {
  const FocusSettings({
    this.on = true,
    this.mode = FocusMode.window,
    this.lines = 3,
    this.dimming = 0.25,
    this.wpm = 220,
    this.auto = false,
    this.pauseOnTouch = true,
    this.sentencePause = true,
    this.askNextChapter = true,
    this.enlarge = false,
    this.haptics = false,
  });
  final bool on;
  final FocusMode mode;

  /// Lines in window mode; the other modes always follow one line.
  final int lines;
  final double dimming;
  final int wpm;

  /// Offer timed movement. It never starts by itself when a book is opened.
  final bool auto;
  final bool pauseOnTouch;
  final bool sentencePause;
  final bool askNextChapter;
  final bool enlarge;
  final bool haptics;

  static const version = 1;
  static const minLines = 1, maxLines = 7;
  static const maxDimming = 0.8;
  static const minWpm = 80, maxWpm = 600;

  int get count => mode == FocusMode.window ? lines : 1;

  Map<String, Object?> toJson() => {
    'version': version, 'on': on, 'mode': mode.name, 'lines': lines, 'dimming': dimming, 'wpm': wpm, 'auto': auto, //
    'pauseOnTouch': pauseOnTouch, 'sentencePause': sentencePause, 'askNextChapter': askNextChapter, 'enlarge': enlarge, 'haptics': haptics,
  };

  factory FocusSettings.fromJson(Map<String, dynamic> j) {
    const d = FocusSettings();
    T get<T>(String key, T fallback) => j[key] is T ? j[key] as T : fallback;
    return FocusSettings(
      on: get('on', d.on),
      mode: FocusMode.values.asNameMap()[j['mode']] ?? d.mode,
      lines: get<num>('lines', d.lines).round().clamp(minLines, maxLines),
      dimming: get<num>('dimming', d.dimming).toDouble().clamp(0, maxDimming),
      wpm: get<num>('wpm', d.wpm).round().clamp(minWpm, maxWpm),
      auto: get('auto', d.auto),
      pauseOnTouch: get('pauseOnTouch', d.pauseOnTouch),
      sentencePause: get('sentencePause', d.sentencePause),
      askNextChapter: get('askNextChapter', d.askNextChapter),
      enlarge: get('enlarge', d.enlarge),
      haptics: get('haptics', d.haptics),
    );
  }

  /// Reads the lens options that were part of the reader appearance up to
  /// version 1.2. Values the user never changed get the new defaults.
  factory FocusSettings.fromReader(Map<String, dynamic> j) => FocusSettings.fromJson({
    'on': j['lens'],
    if (j['radius'] case final num r) 'lines': r * 2 + 1,
    if (j['dimming'] != 0.6) 'dimming': j['dimming'],
    if (j['wpm'] != 180) 'wpm': j['wpm'],
    'enlarge': j['enlarge'],
    'haptics': j['haptics'],
  });

  FocusSettings change(String key, Object value) => FocusSettings.fromJson({...toJson(), key: value});
}

/// Time for the lens to stay on a line of [words] words.
Duration dwell(int words, FocusSettings s, {bool sentenceEnd = false}) {
  final reading = words * 60000 / s.wpm + (sentenceEnd && s.sentencePause ? 350 : 0);
  return Duration(milliseconds: reading.round().clamp(400, 60000));
}
