import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/engines/asr/speech_recognizer.dart';
import 'package:readzen/engines/assessment/reading_assessment.dart';
import 'package:readzen/engines/audio_focus.dart';
import 'package:readzen/engines/sound_player.dart';
import 'package:readzen/engines/tts/local_tts.dart';
import 'package:readzen/features/library/folder_import.dart';
import 'package:readzen/features/speak/recorder.dart';

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true; // one per test
  return AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
}

class FakeTts implements LocalTts {
  List<TtsVoice> voices = const [TtsVoice('en-a', 'en-US'), TtsVoice('nl-a', 'nl-NL')];
  final spoken = <String>[];
  Completer<bool>? _c;
  void Function(int, int)? onWord;
  bool fail = false;

  void finish() {
    final c = _c;
    _c = null;
    c?.complete(true);
  }

  @override
  Future<List<TtsVoice>> offlineVoices(String language) async => [
    for (final v in voices)
      if (v.locale.startsWith(language)) v,
  ];
  @override
  Future<int> maxLength(TtsVoice voice) async => 200;
  final prepared = <String>[];
  @override
  void prepare(String text, {required TtsVoice voice, double rate = 1}) => prepared.add(text);
  @override
  Future<bool> speak(
    String text, {
    required TtsVoice voice,
    double rate = 1,
    double pitch = 1,
    double volume = 1,
    void Function(int start, int end)? onWord,
  }) {
    if (fail) throw const TtsException('x');
    spoken.add(text);
    this.onWord = onWord;
    return (_c = Completer<bool>()).future;
  }

  @override
  Future<void> stop() async {
    final c = _c;
    _c = null;
    c?.complete(false);
  }
}

class FakeFocus implements AudioFocus {
  void Function()? interrupt;
  @override
  Future<void> acquire(void Function() onInterrupted, {bool speech = false}) async => interrupt = onInterrupted;
  @override
  Future<void> release() async => interrupt = null;
}

class FakePlayer implements SoundPlayer {
  static final log = <String>[];
  @override
  Future<void> loopAsset(String asset, double volume) async => log.add('loop $asset');
  @override
  Future<void> playFile(String path) async => log.add('file');
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> pause() async => log.add('pause');
  @override
  Future<void> resume() async => log.add('resume');
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}

class FakeRecorder implements VoiceRecorder {
  bool allowed = true;
  bool open = false;
  String? path;
  void Function()? interrupt;
  @override
  Future<bool> requestPermission() async => allowed;
  @override
  Future<void> start(String path, {required void Function(double) onLevel, required void Function() onInterrupted}) async {
    this.path = path;
    File(path).writeAsBytesSync([1]);
    open = true;
    interrupt = onInterrupted;
    onLevel(0.5);
  }

  @override
  Future<void> stop() async => open = false;
  @override
  Future<void> cancel() async => open = false;
}

class FakeRecognizer implements SpeechRecognizer {
  String text = '';
  @override
  String get engine => 'fake';
  @override
  Future<Transcription> transcribe({required String wavPath, required String modelFolder, required String language}) async =>
      Transcription(text, const SpeechActivity(Duration(seconds: 6), [(0.2, 3), (3.8, 6)], [0.8], false));
  @override
  void cancel() {}
}

class FakeFolders implements FolderAccess {
  PickedFolder? folder;
  final contents = <String, List<int>>{};

  void add(String path, List<int> bytes) {
    final parts = path.split('/');
    contents[path] = bytes;
    final file = FolderFile(uri: path, name: parts.last, size: bytes.length, folders: parts.sublist(0, parts.length - 1));
    folder = PickedFolder(folder?.name ?? 'Download', [...?folder?.files, file]);
  }

  @override
  Future<PickedFolder?> pick() async => folder;
  @override
  Future<FolderFile?> pickDownload() async => folder?.files.firstOrNull;
  @override
  Future<void> copy(FolderFile file, String path) => File(path).writeAsBytes(contents[file.uri]!);
}
