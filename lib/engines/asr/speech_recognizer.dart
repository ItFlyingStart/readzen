import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../assessment/reading_assessment.dart';
import 'wav.dart';

class Transcription {
  const Transcription(this.text, this.activity);
  final String text;
  final SpeechActivity activity;
}

/// On-device speech recognition. Implementations must not use the network.
abstract class SpeechRecognizer {
  /// Name and version stored with each assessment.
  String get engine;
  Future<Transcription> transcribe({required String wavPath, required String modelFolder, required String language});

  /// Abandons the running transcription, whose future completes with an error.
  void cancel();
}

class RecognizerCancelled implements Exception {}

/// Whisper models running in sherpa-onnx, on a separate isolate.
class WhisperRecognizer implements SpeechRecognizer {
  @override
  String get engine => 'sherpa-onnx 2.0.4 / whisper';

  Isolate? _isolate;
  Completer<Transcription>? _running;

  @override
  Future<Transcription> transcribe({required String wavPath, required String modelFolder, required String language}) async {
    cancel();
    final done = _running = Completer<Transcription>();
    final port = ReceivePort();
    try {
      _isolate = await Isolate.spawn(
        _work,
        (port.sendPort, wavPath, modelFolder, language),
        onError: port.sendPort,
        onExit: port.sendPort,
      );
      port.listen((m) {
        if (done.isCompleted) return;
        m is Transcription ? done.complete(m) : done.completeError(StateError('recognizer failed'));
      });
      return await done.future;
    } finally {
      port.close();
      if (_running == done) _isolate = _running = null;
    }
  }

  @override
  void cancel() {
    // A native call already in progress finishes, but its result is dropped.
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    final r = _running;
    _running = null;
    if (r != null && !r.isCompleted) r.completeError(RecognizerCancelled());
  }

  static void _work((SendPort, String, String, String) args) {
    final (port, wavPath, folder, language) = args;
    final wav = readWav(File(wavPath).readAsBytesSync());
    final activity = detectSpeech(wav.samples, wav.rate);
    if (activity.speech.isEmpty) return port.send(Transcription('', activity));
    sherpa.initBindings();
    final recognizer = sherpa.OfflineRecognizer(
      sherpa.OfflineRecognizerConfig(
        model: sherpa.OfflineModelConfig(
          whisper: sherpa.OfflineWhisperModelConfig(
            encoder: p.join(folder, 'encoder.onnx'),
            decoder: p.join(folder, 'decoder.onnx'),
            language: language,
            task: 'transcribe',
          ),
          tokens: p.join(folder, 'tokens.txt'),
          numThreads: 2,
          debug: false, // the engine would otherwise log transcripts
          modelType: 'whisper',
        ),
      ),
    );
    try {
      final parts = <String>[];
      for (final (s, e) in splitForRecognizer(activity, wav.samples.length, wav.rate)) {
        final stream = recognizer.createStream();
        try {
          stream.acceptWaveform(samples: Float32List.sublistView(wav.samples, s, e), sampleRate: wav.rate);
          recognizer.decode(stream);
          parts.add(recognizer.getResult(stream).text.trim());
        } finally {
          stream.free();
        }
      }
      port.send(Transcription(parts.join(' ').trim(), activity));
    } finally {
      recognizer.free();
    }
  }
}
