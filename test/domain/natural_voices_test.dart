import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:readzen/core/storage.dart';
import 'package:readzen/engines/asr/wav.dart';
import 'package:readzen/engines/tts/local_tts.dart';
import 'package:readzen/engines/tts/natural_tts.dart';
import 'package:readzen/features/narration/voice_store.dart';
import 'package:readzen/features/speak/model_store.dart';

import '../fakes.dart';

class _Synth implements SpeechSynth {
  final asked = <String>[];
  final waiting = <Completer<SpokenAudio>>[];
  bool closed = false;
  @override
  Future<SpokenAudio> say(SpeechRequest request, {required String voices, required String path}) {
    asked.add(request.text);
    final c = Completer<SpokenAudio>();
    waiting.add(c);
    return c.future;
  }

  void finish() => waiting.removeAt(0).complete(const SpokenAudio('x.wav', Duration.zero, Duration(seconds: 2)));
  @override
  void drop() {
    for (final c in waiting) {
      c.completeError(StateError('dropped'));
    }
    waiting.clear();
  }

  @override
  void close() => closed = true;
}

class _Player implements SpeechPlayer {
  Completer<void>? playing;
  late void Function(Duration) position;
  @override
  Future<void> play(String path, {required double volume, required double pitch, required void Function(Duration) onPosition}) {
    position = onPosition;
    return (playing = Completer()).future;
  }

  @override
  Future<void> stop() async {
    if (playing?.isCompleted == false) playing!.complete();
  }
}

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late Directory dir;
  late AppStorage storage;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('readzen_nv');
    storage = AppStorage(dir);
    await storage.prepare();
  });
  tearDown(() => dir.delete(recursive: true));

  Uint8List package({bool complete = true}) {
    final a = Archive();
    for (final n in naturalVoiceFiles.skip(complete ? 0 : 1)) {
      a.addFile(ArchiveFile.bytes('voices/$n', utf8.encode('content of $n')));
    }
    a.addFile(ArchiveFile.bytes('../evil', [1]));
    return Uint8List.fromList(BZip2Encoder().encode(TarEncoder().encodeBytes(a)));
  }

  Future<void> Function(String) write(List<int> bytes) =>
      (path) => File(path).writeAsBytes(bytes);

  VoiceStore store(Uint8List bytes, {int? free}) =>
      VoiceStore(storage, sha256: sha256.convert(bytes).toString(), freeSpace: () async => free);

  test('installs only the exact voice file, and removes it', () async {
    Matcher fails(ModelError e) => throwsA(isA<ModelException>().having((x) => x.error, 'error', e));
    final good = package(), short = package(complete: false);
    final s = store(good);
    expect(await s.installed(), isNull);
    await expectLater(s.install(write(good.sublist(0, good.length - 1))), fails(ModelError.unsupported));
    await expectLater(store(short).install(write(short)), fails(ModelError.incomplete));
    await expectLater(store(good, free: 100).install(write(good), size: 100), fails(ModelError.noSpace));
    expect(await s.installed(), isNull);
    await s.install(write(good));
    expect(await s.installed(), greaterThan(100));
    expect(storage.temp.listSync(), isEmpty);
    expect([for (final f in VoiceStore.folder(storage).listSync()) p.basename(f.path)]..sort(), [...naturalVoiceFiles]..sort());
    await s.remove();
    expect(await s.installed(), isNull);
  });

  test('natural voices come first, and only for languages they know', () async {
    final good = package();
    final all = AllVoices(
      natural: NaturalTts(voices: VoiceStore.folder(storage), temp: storage.temp, synth: _Synth(), player: _Player()),
      android: FakeTts(),
    );
    expect([for (final v in await all.offlineVoices('nl')) v.name], ['nl-a']);
    await store(good).install(write(good));
    final dutch = await all.offlineVoices('nl');
    expect((dutch.length, dutch.first.name, dutch.last.name), (11, 'natural:0', 'nl-a'));
    expect(await all.offlineVoices('la'), isEmpty);
  });

  group('speaking', () {
    late _Synth synth;
    late _Player player;
    late NaturalTts tts;
    const voice = TtsVoice('natural:2', 'en', speaker: 2);
    setUp(() {
      synth = _Synth();
      player = _Player();
      tts = NaturalTts(voices: dir, temp: storage.temp, synth: synth, player: player, idle: const Duration(milliseconds: 20));
    });

    test('has the next sentence ready and marks words in order', () async {
      final words = <String>[];
      const text = 'One, two three.';
      final first = tts.speak(text, voice: voice, onWord: (s, e) => words.add(text.substring(s, e)));
      tts.prepare('Next one.', voice: voice);
      expect(synth.asked, [text, 'Next one.']);
      synth.finish();
      await settle();
      for (final ms in [0, 100, 900, 1000, 1900]) {
        player.position(Duration(milliseconds: ms));
      }
      expect(words, ['One,', 'two', 'three.']);
      synth.finish();
      player.playing!.complete();
      expect(await first, isTrue);
      final second = tts.speak('Next one.', voice: voice);
      await settle();
      expect(synth.asked, hasLength(2)); // not made twice
      player.playing!.complete();
      expect(await second, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(synth.closed, isTrue); // memory is freed after a while
    });

    test('stops while a sentence is being made or played', () async {
      final a = tts.speak('First.', voice: voice);
      await tts.stop();
      expect(await a, isFalse);
      final b = tts.speak('First.', voice: voice);
      synth.finish();
      await settle();
      await tts.stop();
      expect(await b, isFalse);
    });

    test('skips text without words and reports failures', () async {
      expect(await tts.speak('* * *', voice: voice), isTrue);
      expect(synth.asked, isEmpty);
      final a = tts.speak('First.', voice: voice);
      synth.waiting.removeAt(0).completeError(StateError('x'));
      await expectLater(a, throwsA(isA<TtsException>()));
    });
  });

  test('cuts the silence around the sound', () {
    const rate = 1000;
    final samples = Float32List(3000)..fillRange(1000, 2000, 0.5);
    final (wav, from, to) = trimmedWav(samples, rate);
    final read = readWav(wav);
    expect((read.rate, read.samples.length), (rate, 50 + 999 + 250));
    expect((from.inMilliseconds, to.inMilliseconds), (50, 1049));
    expect(readWav(trimmedWav(Float32List(100), rate).$1).samples, isNotEmpty);
  });
}
