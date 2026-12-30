import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/settings/prefs.dart';
import '../../core/text/segmentation.dart';
import '../../engines/audio_focus.dart';
import '../../engines/tts/local_tts.dart';

enum NarrationState { idle, initializing, speaking, paused, completed, error }

enum NarrationProblem { noVoice, engine }

class NarrationText {
  const NarrationText(this.text, this.sentences);
  final String text;
  final List<TextSpanRange> sentences;
}

/// Reads a chapter aloud, one sentence at a time.
class NarrationController extends ChangeNotifier {
  NarrationController({
    required this.tts,
    required this.focus,
    required this.prefs,
    required this.onSpeech,
    required this.nextChapter,
    required this.onListened,
  });
  final LocalTts tts;
  final AudioFocus focus;
  final NarrationPrefs Function() prefs;

  /// Current sentence and, when the engine reports it, the current word.
  final void Function(TextSpanRange? sentence, TextSpanRange? word) onSpeech;

  /// Opens the next chapter, or returns null at the end of the book.
  final Future<NarrationText?> Function() nextChapter;
  final void Function(DateTime startedAt, int seconds) onListened;

  NarrationState state = NarrationState.idle;
  NarrationProblem? problem;
  List<TtsVoice> voices = const [];
  NarrationText? _source;
  int _index = 0;

  /// Bumped on every stop and seek; work from an older generation is ignored.
  int _generation = 0;
  final _listening = Stopwatch();
  DateTime? _startedAt;
  bool _disposed = false;

  bool get active => state != NarrationState.idle;
  bool get speaking => state == NarrationState.speaking;

  TtsVoice? get voice => voices.where((v) => v.name == prefs().voice).firstOrNull ?? voices.firstOrNull;

  void _set(NarrationState s, [NarrationProblem? p]) {
    if (_disposed) return;
    state = s;
    problem = p;
    if (s == NarrationState.speaking) {
      _startedAt ??= DateTime.now();
      _listening.start();
    } else {
      _listening.stop();
      final seconds = _listening.elapsed.inSeconds;
      if (seconds > 0) onListened(_startedAt!, seconds);
      _listening.reset();
      _startedAt = null;
    }
    notifyListeners();
  }

  Future<void> start(NarrationText source, int offset, String language) async {
    final g = ++_generation;
    await tts.stop();
    _set(NarrationState.initializing);
    try {
      voices = await tts.offlineVoices(language);
    } catch (_) {
      if (g == _generation) _set(NarrationState.error, NarrationProblem.engine);
      return;
    }
    if (g != _generation) return;
    if (voices.isEmpty) return _set(NarrationState.error, NarrationProblem.noVoice);
    _source = source;
    _index = _sentenceAt(source, offset);
    await _play();
  }

  int _sentenceAt(NarrationText s, int offset) {
    final i = s.sentences.indexWhere((r) => r.end > offset);
    return i < 0 ? (s.sentences.isEmpty ? 0 : s.sentences.length - 1) : i;
  }

  Future<void> _play() async {
    final g = ++_generation;
    await tts.stop();
    if (g != _generation) return;
    try {
      await focus.acquire(pause, speech: true);
      final max = await tts.maxLength(voice!);
      if (g != _generation) return;
      _set(NarrationState.speaking);
      while (true) {
        final source = _source!;
        while (_index < source.sentences.length) {
          final sentence = source.sentences[_index];
          onSpeech(sentence, null);
          final parts = chunk(source.text, sentence, max);
          for (final (i, part) in parts.indexed) {
            final p = prefs();
            final speaking = tts.speak(
              source.text.substring(part.start, part.end),
              voice: voice!,
              rate: p.rate,
              pitch: p.pitch,
              volume: p.volume,
              onWord: (s, e) {
                if (g == _generation) onSpeech(sentence, TextSpanRange(part.start + s, part.start + e));
              },
            );
            final next = i + 1 < parts.length
                ? parts[i + 1]
                : _index + 1 < source.sentences.length
                ? chunk(source.text, source.sentences[_index + 1], max).firstOrNull
                : null;
            if (next != null) tts.prepare(source.text.substring(next.start, next.end), voice: voice!, rate: p.rate);
            final finished = await speaking;
            if (g != _generation) return;
            if (!finished) return pause();
          }
          _index++;
        }
        final next = await nextChapter();
        if (g != _generation) return;
        if (next == null) {
          onSpeech(null, null);
          _set(NarrationState.completed);
          return unawaited(focus.release());
        }
        _source = next;
        _index = 0;
      }
    } catch (_) {
      if (g == _generation) {
        _generation++;
        _set(NarrationState.error, NarrationProblem.engine);
      }
    }
  }

  /// Android has no true pause for speech; resuming repeats the sentence.
  void pause() {
    if (state != NarrationState.speaking && state != NarrationState.initializing) return;
    _generation++;
    unawaited(tts.stop());
    _set(_source == null ? NarrationState.idle : NarrationState.paused);
  }

  Future<void> resume() async {
    if (state == NarrationState.paused) await _play();
  }

  /// Moves by whole sentences; zero repeats the current one.
  Future<void> seek(int delta) async {
    final s = _source;
    if (s == null || s.sentences.isEmpty) return;
    _index = (_index + delta).clamp(0, s.sentences.length - 1);
    if (state == NarrationState.speaking) return _play();
    onSpeech(s.sentences[_index], null);
    _set(NarrationState.paused);
  }

  /// Applies changed voice or speed from the start of the current sentence.
  Future<void> reload() async {
    if (speaking) await _play();
  }

  Future<void> stop() async {
    _generation++;
    _source = null;
    onSpeech(null, null);
    _set(NarrationState.idle);
    await tts.stop();
    await focus.release();
  }

  @override
  void dispose() {
    if (active) {
      _generation++;
      _set(NarrationState.idle);
      unawaited(tts.stop());
      unawaited(focus.release());
    }
    _disposed = true;
    super.dispose();
  }
}
