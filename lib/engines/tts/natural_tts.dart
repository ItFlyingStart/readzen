import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'local_tts.dart';

/// Languages the natural voices can read.
const naturalLanguages = {
  'ar', 'bg', 'cs', 'da', 'de', 'el', 'en', 'es', 'et', 'fi', 'fr', 'hi', 'hr', 'hu', 'id', 'it', //
  'ja', 'ko', 'lt', 'lv', 'nl', 'pl', 'pt', 'ro', 'ru', 'sk', 'sl', 'sv', 'tr', 'uk', 'vi',
};

/// Files the natural voices consist of. The engine ends the app when one is
/// missing or damaged, so they are only installed complete and checked.
const naturalVoiceFiles = [
  'duration_predictor.int8.onnx', 'text_encoder.int8.onnx', 'vector_estimator.int8.onnx', 'vocoder.int8.onnx', //
  'tts.json', 'unicode_indexer.bin', 'voice.bin',
];

const _speakers = 10;

/// A spoken sentence in a file, with the part of it that holds sound.
@immutable
class SpokenAudio {
  const SpokenAudio(this.path, this.from, this.to);
  final String path;
  final Duration from;
  final Duration to;
}

@immutable
class SpeechRequest {
  const SpeechRequest(this.text, this.language, this.speaker, this.speed);
  final String text;
  final String language;
  final int speaker;
  final double speed;
  @override
  bool operator ==(Object other) =>
      other is SpeechRequest && other.text == text && other.language == language && other.speaker == speaker && other.speed == speed;
  @override
  int get hashCode => Object.hash(text, language, speaker, speed);
}

/// Turns text into sound files, one after another.
abstract class SpeechSynth {
  Future<SpokenAudio> say(SpeechRequest request, {required String voices, required String path});

  /// Forgets requests that have not started. Their futures end with an error.
  void drop();

  /// Frees the memory the voices take.
  void close();
}

abstract class SpeechPlayer {
  /// Completes at the end of the file or when stopped.
  Future<void> play(String path, {required double volume, required double pitch, required void Function(Duration) onPosition});
  Future<void> stop();
}

/// Lifelike voices that the reader added. They run on the phone itself.
class NaturalTts implements LocalTts {
  NaturalTts({required this.voices, required this.temp, SpeechSynth? synth, SpeechPlayer? player, this.idle = const Duration(minutes: 1)})
    : _synth = synth ?? SherpaSynth(),
      _player = player ?? DeviceSpeechPlayer();

  /// Folder of the installed voices; empty or missing when there are none.
  final Directory voices;
  final Directory temp;

  /// How long the voices stay in memory after the last sentence.
  final Duration idle;
  final SpeechSynth _synth;
  final SpeechPlayer _player;

  /// The latest sentences, so that repeating one is immediate.
  final _made = <SpeechRequest, Future<SpokenAudio>>{};
  Completer<bool>? _current;
  Timer? _idleTimer;
  int _files = 0;

  static bool isNatural(TtsVoice v) => v.speaker != null;

  @override
  Future<List<TtsVoice>> offlineVoices(String language) async {
    if (!naturalLanguages.contains(language)) return const [];
    if (!await File(p.join(voices.path, naturalVoiceFiles.last)).exists()) return const [];
    return [for (var i = 0; i < _speakers; i++) TtsVoice('natural:$i', language, speaker: i)];
  }

  /// Longer text would let the reader wait too long for the first word.
  @override
  Future<int> maxLength(TtsVoice voice) async => 280;

  SpeechRequest _request(String text, TtsVoice voice, double rate) => SpeechRequest(text, voice.locale, voice.speaker!, rate);

  Future<SpokenAudio> _audio(SpeechRequest r) {
    final known = _made.remove(r);
    if (known != null) return _made[r] = known;
    while (_made.length > 3) {
      _discard(_made.remove(_made.keys.first)!);
    }
    final made = _synth.say(r, voices: voices.path, path: p.join(temp.path, '${_files++}.wav'));
    _made[r] = made;
    made.then<void>(
      (_) {},
      onError: (_) {
        if (_made[r] == made) _made.remove(r);
      },
    );
    return made;
  }

  void _discard(Future<SpokenAudio> audio) => audio.then<void>((a) => File(a.path).delete().then<void>((_) {}), onError: (_) {}).ignore();

  static bool _silent(String text) => !text.contains(RegExp(r'[\p{L}\p{N}]', unicode: true));

  @override
  void prepare(String text, {required TtsVoice voice, double rate = 1}) {
    if (!_silent(text)) _audio(_request(text, voice, rate)).ignore();
  }

  @override
  Future<bool> speak(
    String text, {
    required TtsVoice voice,
    double rate = 1,
    double pitch = 1,
    double volume = 1,
    void Function(int start, int end)? onWord,
  }) {
    _idleTimer?.cancel();
    final done = _current = Completer<bool>();
    unawaited(_speak(done, text, _request(text, voice, rate), pitch, volume, onWord));
    return done.future.whenComplete(() {
      if (_current == done) _rest();
    });
  }

  Future<void> _speak(
    Completer<bool> done,
    String text,
    SpeechRequest r,
    double pitch,
    double volume,
    void Function(int, int)? onWord,
  ) async {
    try {
      if (!_silent(text)) {
        final audio = await _audio(r);
        if (done.isCompleted) return;
        final words = wordTimes(text, audio.from, audio.to);
        var last = -1;
        await _player.play(
          audio.path,
          volume: volume,
          pitch: pitch,
          onPosition: (at) {
            final i = words.lastIndexWhere((w) => w.at <= at);
            if (done.isCompleted || i <= last) return;
            last = i;
            onWord?.call(words[i].start, words[i].end);
          },
        );
      }
      if (!done.isCompleted) done.complete(true);
    } catch (_) {
      if (!done.isCompleted) done.completeError(const TtsException('natural'));
    }
  }

  void _rest() {
    _idleTimer?.cancel();
    _idleTimer = Timer(idle, () {
      _synth.close();
      _made.values.forEach(_discard);
      _made.clear();
    });
  }

  @override
  Future<void> stop() async {
    final c = _current;
    _current = null;
    if (c == null) return;
    if (!c.isCompleted) c.complete(false);
    _synth.drop();
    _rest();
    await _player.stop();
  }
}

/// When each word of [text] is roughly heard, if it sounds from [from] to [to].
/// The engine does not tell, so longer words and pauses get more time.
List<({Duration at, int start, int end})> wordTimes(String text, Duration from, Duration to) {
  final words = RegExp(r'\S+').allMatches(text).where((m) => !NaturalTts._silent(m[0]!)).toList();
  double weight(String w) {
    final digits = RegExp(r'\d').allMatches(w).length;
    return 1.5 + w.length + digits * 3 + (RegExp(r'[,;:.!?…]["”’)]*$').hasMatch(w) ? 4 : 0);
  }

  // The pause after the last word is not part of the sound.
  final weights = [for (final m in words) weight(m == words.last ? m[0]!.replaceAll(RegExp(r'[.!?…]'), '') : m[0]!)];
  final total = weights.fold(0.0, (a, b) => a + b);
  var before = 0.0;
  return [
    for (final (i, m) in words.indexed)
      (at: from + (to - from) * ((before += weights[i]) - weights[i]) * (1 / total), start: m.start, end: m.end),
  ];
}

class DeviceSpeechPlayer implements SpeechPlayer {
  // Interruptions are handled by AudioFocus, which never resumes by itself.
  late final _player = AudioPlayer(handleInterruptions: false);
  bool _used = false;
  int _generation = 0;

  @override
  Future<void> play(String path, {required double volume, required double pitch, required void Function(Duration) onPosition}) async {
    final g = ++_generation;
    _used = true;
    await _player.setVolume(volume);
    if (_player.pitch != pitch) await _player.setPitch(pitch);
    await _player.setFilePath(path);
    if (g != _generation) return;
    final timer = Timer.periodic(const Duration(milliseconds: 50), (_) => onPosition(_player.position));
    try {
      await _player.play();
      if (g == _generation) await _player.pause(); // ready for the next file
    } finally {
      timer.cancel();
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    if (_used) await _player.stop();
  }
}

/// Supertonic voices running in sherpa-onnx, on a separate isolate.
class SherpaSynth implements SpeechSynth {
  final _waiting = <(SpeechRequest, String, String, Completer<SpokenAudio>)>[];
  Completer<SpokenAudio>? _running;
  SendPort? _to;
  ReceivePort? _from;
  bool _starting = false;

  @override
  Future<SpokenAudio> say(SpeechRequest request, {required String voices, required String path}) {
    final done = Completer<SpokenAudio>();
    _waiting.add((request, voices, path, done));
    _next();
    return done.future;
  }

  Future<void> _next() async {
    if (_running != null || _starting || _waiting.isEmpty) return;
    if (_to == null) {
      _starting = true;
      final port = _from = ReceivePort();
      final ready = Completer<SendPort?>();
      port.listen((m) {
        if (m is SendPort) return ready.complete(m);
        if (_from != port) {
          // Closed before; only its end still matters.
          if (m is! SpokenAudio) port.close();
          return;
        }
        final r = _running;
        _running = null;
        if (m is SpokenAudio) {
          r?.complete(m);
        } else {
          // The isolate failed or ended.
          if (!ready.isCompleted) ready.complete(null);
          r?.completeError(StateError('speech failed'));
          _from = _to = null;
          port.close();
        }
        unawaited(_next());
      });
      try {
        await Isolate.spawn(_work, port.sendPort, onError: port.sendPort, onExit: port.sendPort);
        _to = await ready.future;
      } catch (_) {
        port.close();
        _from = null;
      }
      _starting = false;
      if (_to == null) return drop();
      if (_waiting.isEmpty) return;
    }
    final (request, voices, path, done) = _waiting.removeAt(0);
    _running = done;
    _to!.send((request, voices, path));
  }

  @override
  void drop() {
    final old = [..._waiting];
    _waiting.clear();
    for (final (_, _, _, done) in old) {
      done.completeError(StateError('dropped'));
    }
  }

  @override
  void close() {
    drop();
    _to?.send(null);
    _running?.completeError(StateError('closed'));
    _running = null;
    _to = _from = null;
  }

  static void _work(SendPort out) {
    final port = ReceivePort();
    sherpa.OfflineTts? tts;
    port.listen((m) {
      if (m is! (SpeechRequest, String, String)) {
        tts?.free();
        return port.close(); // ends the isolate
      }
      final (r, voices, path) = m;
      final engine = tts ??= _load(voices);
      final audio = engine.generateWithConfig(
        // Angle brackets would be read as commands to the voice.
        text: r.text.replaceAll(RegExp(r'[<>\s]+'), ' '),
        config: sherpa.OfflineTtsGenerationConfig(sid: r.speaker, speed: r.speed, extra: {'lang': r.language}),
      );
      if (audio.samples.isEmpty) throw StateError('no sound');
      final (wav, from, to) = trimmedWav(audio.samples, audio.sampleRate);
      File(path)
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(wav);
      out.send(SpokenAudio(path, from, to));
    });
    out.send(port.sendPort);
  }

  static sherpa.OfflineTts _load(String voices) {
    sherpa.initBindings();
    String file(int i) => p.join(voices, naturalVoiceFiles[i]);
    return sherpa.OfflineTts(
      sherpa.OfflineTtsConfig(
        model: sherpa.OfflineTtsModelConfig(
          supertonic: sherpa.OfflineTtsSupertonicModelConfig(
            durationPredictor: file(0),
            textEncoder: file(1),
            vectorEstimator: file(2),
            vocoder: file(3),
            ttsJson: file(4),
            unicodeIndexer: file(5),
            voiceStyle: file(6),
          ),
          numThreads: 2,
          debug: false, // the engine would otherwise log the text
        ),
      ),
    );
  }
}

/// A WAV file of [samples] without the long silence around the sound, and
/// where the sound starts and ends in it. A short pause stays at the end.
(Uint8List, Duration, Duration) trimmedWav(Float32List samples, int rate) {
  var first = samples.indexWhere((s) => s.abs() > 0.01), last = samples.lastIndexWhere((s) => s.abs() > 0.01);
  if (first < 0) (first, last) = (0, 0);
  final start = (first - rate ~/ 20).clamp(0, samples.length), end = (last + rate ~/ 4).clamp(start, samples.length);
  final n = end - start;
  final d = ByteData(44 + n * 2);
  void tag(int at, String s) {
    for (var i = 0; i < 4; i++) {
      d.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  d.setUint32(4, 36 + n * 2, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  d
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, rate, Endian.little)
    ..setUint32(28, rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  tag(36, 'data');
  d.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    d.setInt16(44 + i * 2, (samples[start + i] * 32767).round().clamp(-32768, 32767), Endian.little);
  }
  Duration time(int at) => Duration(microseconds: at * 1000000 ~/ rate);
  return (d.buffer.asUint8List(), time(first - start), time(last - start));
}
