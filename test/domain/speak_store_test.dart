import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/storage.dart';
import 'package:readzen/engines/asr/wav.dart';
import 'package:readzen/features/speak/model_store.dart';
import 'package:readzen/features/speak/recording_store.dart';

import '../epub_fixture.dart';
import '../fakes.dart';
import 'package:readzen/features/library/book_repository.dart';

void main() {
  late AppDatabase db;
  late Directory dir;
  late AppStorage storage;
  late ModelStore models;
  int? free;
  setUp(() async {
    db = memoryDb();
    dir = await Directory.systemTemp.createTemp('readzen_sp');
    storage = AppStorage(dir);
    await storage.prepare();
    free = null;
    models = ModelStore(db, storage, freeSpace: () async => free);
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  Archive archive({bool tokens = true, String base = 'tiny'}) {
    final a = Archive();
    void add(String n, String c) => a.addFile(ArchiveFile.bytes('m/$n', utf8.encode(c)));
    add('$base-encoder.onnx', 'full encoder is larger');
    add('$base-encoder.int8.onnx', 'enc');
    add('$base-decoder.int8.onnx', 'dec');
    if (tokens) add('$base-tokens.txt', 'tok');
    return a;
  }

  test('installs from zip and tar.bz2, preferring the small files', () async {
    final files = {
      'm.zip': ZipEncoder().encode(archive()),
      'm.tar.bz2': BZip2Encoder().encode(TarEncoder().encodeBytes(archive())),
    };
    for (final e in files.entries) {
      final c = await models.inspect(e.key, Stream.value(e.value));
      expect((c.name, c.languages, c.license), ('Whisper tiny', 'multi', ''));
      expect(c.sha256, sha256.convert(e.value).toString());
      await models.install(c);
      final m = (await db.select(db.speechModels).get()).last;
      expect(File('${models.folderOf(m)}/encoder.onnx').readAsStringSync(), 'enc');
      expect((supportsLanguage(m, 'nl'), supportsLanguage(m, 'de')), (true, false));
      await models.remove(m);
      expect(Directory(models.folderOf(m)).existsSync(), isFalse);
      expect(storage.temp.listSync(), isEmpty);
    }
  });

  test('recognizes English-only models', () async {
    final c = await models.inspect('m.zip', Stream.value(ZipEncoder().encode(archive(base: 'base.en'))));
    expect(c.languages, 'en');
  });

  test('refuses incomplete, damaged, unknown and oversized files', () async {
    Matcher fails(ModelError e) => throwsA(isA<ModelException>().having((x) => x.error, 'error', e));
    await expectLater(models.inspect('m.zip', Stream.value(ZipEncoder().encode(archive(tokens: false)))), fails(ModelError.incomplete));
    await expectLater(models.inspect('m.tar.bz2', Stream.value([1, 2, 3])), throwsA(isA<ModelException>()));
    await expectLater(models.inspect('m.gguf', const Stream.empty()), fails(ModelError.unsupported));
    free = 100;
    await expectLater(models.inspect('m.zip', const Stream.empty(), size: 100), fails(ModelError.noSpace));
    expect(storage.temp.listSync(), isEmpty);
  });

  test('purge removes unsaved and expired audio only', () async {
    final id = (await BookRepository(db, storage).import('a.epub', Stream.value(buildEpub(['<p>x</p>'])))).bookId;
    for (final (name, day) in [('old.wav', 1), ('new.wav', 20)]) {
      File('${storage.recordings.path}/$name').writeAsBytesSync([1]);
      await db
          .into(db.recordings)
          .insert(
            RecordingsCompanion.insert(
              bookId: id, chapter: 0, rangeStart: 0, rangeEnd: 1, fileName: name, durationMs: 1, language: 'en', //
              createdAt: DateTime(2026, 1, day),
            ),
          );
    }
    File('${storage.recordings.path}/orphan.wav').writeAsBytesSync([1]);
    final store = RecordingStore(db, storage);
    List<String> files() => [for (final f in storage.recordings.listSync()) f.uri.pathSegments.last]..sort();
    await store.purge(keepDays: 0, now: DateTime(2026, 1, 21));
    expect(files(), ['new.wav', 'old.wav']);
    await store.purge(keepDays: 7, now: DateTime(2026, 1, 21));
    expect(files(), ['new.wav']);
    await store.deleteAll();
    expect(files(), isEmpty);
  });

  test('reads bundled and interrupted WAV files', () {
    final bytes = File('assets/ambience/waves.wav').readAsBytesSync();
    final w = readWav(bytes);
    expect((w.rate, w.samples.length), (16000, 256000));
    final cut = Uint8List.fromList(bytes.sublist(0, 1044))..buffer.asByteData().setUint32(40, 0, Endian.little);
    expect(readWav(cut).samples, hasLength(500));
    expect(() => readWav(Uint8List(3)), throwsFormatException);
  });
}
