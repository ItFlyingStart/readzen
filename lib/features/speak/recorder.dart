import 'dart:async';

import 'package:record/record.dart';

/// Records the user's voice to a private file. The microphone is only open
/// between [start] and [stop] or [cancel].
abstract class VoiceRecorder {
  Future<bool> requestPermission();

  /// [onLevel] receives loudness from 0 to 1. [onInterrupted] is called when
  /// Android takes the microphone away, for example for a call.
  Future<void> start(String path, {required void Function(double) onLevel, required void Function() onInterrupted});
  Future<void> stop();
  Future<void> cancel();
}

class MicrophoneRecorder implements VoiceRecorder {
  AudioRecorder? _recorder;
  final _subs = <StreamSubscription<void>>[];

  @override
  Future<bool> requestPermission() async {
    final r = AudioRecorder();
    try {
      return await r.hasPermission();
    } finally {
      await r.dispose();
    }
  }

  @override
  Future<void> start(String path, {required void Function(double) onLevel, required void Function() onInterrupted}) async {
    await _close();
    final r = _recorder = AudioRecorder();
    try {
      await r.start(const RecordConfig(encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1), path: path);
    } catch (_) {
      await _close();
      rethrow;
    }
    _subs
      ..add(r.onAmplitudeChanged(const Duration(milliseconds: 100)).listen((a) => onLevel(((a.current + 50) / 50).clamp(0, 1).toDouble())))
      ..add(r.onStateChanged().where((s) => s == RecordState.pause).listen((_) => onInterrupted()));
  }

  @override
  Future<void> stop() async {
    await _recorder?.stop();
    await _close();
  }

  @override
  Future<void> cancel() async {
    await _recorder?.cancel();
    await _close();
  }

  Future<void> _close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    final r = _recorder;
    _recorder = null;
    await r?.dispose();
  }
}
