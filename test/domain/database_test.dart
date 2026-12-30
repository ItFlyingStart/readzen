import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/storage.dart';
import 'package:readzen/core/text/blocks.dart';
import 'package:readzen/core/text/segmentation.dart';
import 'package:readzen/features/library/book_repository.dart';

import '../epub_fixture.dart';

void main() {
  late AppDatabase db;
  late Directory dir;
  late BookRepository repo;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    dir = await Directory.systemTemp.createTemp('readzen_test');
    final storage = AppStorage(dir);
    await storage.prepare();
    repo = BookRepository(db, storage);
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });
  Future<ImportResult> import([String body = '<p>one two three four five six</p>']) =>
      repo.import('b.epub', Stream.value(buildEpub([body])));

  test('imports once and detects duplicates', () async {
    final a = await import();
    final b = await import();
    expect((a.duplicate, b.duplicate, b.bookId), (false, true, a.bookId));
    expect((await db.select(db.books).getSingle()).totalWords, 6);
  });

  test('importing a book again repairs its chapters and keeps the places in it', () async {
    final file = buildEpub(['<p>Contents</p>', '<p>One two three four.</p><p>Five six seven eight nine.</p>']);
    final id = (await repo.import('b.epub', Stream.value(file))).bookId;
    // As an older version read it: one chapter more, and other text in front.
    await (db.delete(db.chapters)..where((c) => c.bookId.equals(id))).go();
    const texts = ['Contents', '1. xxi\n2. xxii', 'Old line\nOne two three four.\nFive six seven eight nine.'];
    for (final (i, t) in texts.indexed) {
      await db.into(db.chapters).insert(ChaptersCompanion.insert(bookId: id, ordinal: i, content: t, blocks: '[]', wordCount: 3));
    }
    final at = texts[2].indexOf('Five');
    final now = DateTime(2026);
    await db
        .into(db.readingPositions)
        .insert(ReadingPositionsCompanion.insert(bookId: Value(id), chapter: 2, textOffset: at, updatedAt: now));
    await db
        .into(db.highlights)
        .insert(HighlightsCompanion.insert(bookId: id, chapter: 2, rangeStart: at, rangeEnd: at + 8, excerpt: 'Five six', createdAt: now));

    final again = await repo.import('b.epub', Stream.value(file));
    expect((again.bookId, again.duplicate, again.repaired), (id, true, true));
    final chapters = await db.select(db.chapters).get();
    expect([for (final c in chapters) c.title], ['Part 1', 'Part 2']);
    final place = await db.select(db.readingPositions).getSingle();
    expect((place.chapter, chapters[1].content.substring(place.textOffset, place.textOffset + 4)), (1, 'Five'));
    final mark = await db.select(db.highlights).getSingle();
    expect((mark.chapter, chapters[1].content.substring(mark.rangeStart, mark.rangeEnd)), (1, 'Five six'));
    expect((await repo.import('b.epub', Stream.value(file))).repaired, isFalse);
  });

  test('a failed import leaves nothing behind', () async {
    await expectLater(repo.import('b.epub', Stream.value([1, 2, 3])), throwsA(isA<ImportException>()));
    await expectLater(repo.import('b.pdf', Stream.value([1])), throwsA(isA<ImportException>()));
    expect(await db.select(db.books).get(), isEmpty);
    expect(repo.storage.books.listSync(), isEmpty);
    expect(repo.storage.temp.listSync(), isEmpty);
  });

  test('rereading on a day counts once, on another day again', () async {
    final id = (await import()).bookId;
    final starts = wordStarts('one two three four five six');
    Future<int> read(String date, int s, int e) =>
        db.recordRange(bookId: id, chapter: 0, date: date, range: TextSpanRange(s, e), starts: starts);
    expect(await read('2026-01-01', 0, 13), 3);
    expect(await read('2026-01-01', 0, 13), 0);
    expect(await read('2026-01-01', 8, 18), 1);
    expect(await read('2026-01-02', 0, 13), 3);
    await db.addDaily('2026-01-01', seconds: 30);
    final days = await db.watchDays().first;
    expect((days['2026-01-01']!.words, days['2026-01-01']!.activeSeconds, days['2026-01-02']!.words), (4, 30, 3));
    expect(await db.select(db.readRanges).get(), hasLength(2));
  });

  test('deleting a book removes its data and files but keeps daily totals', () async {
    final id = (await import()).bookId;
    await db.recordRange(bookId: id, chapter: 0, date: '2026-01-01', range: const TextSpanRange(0, 5), starts: [0, 4]);
    await db.savePosition(id, 0, 3, 0.5, DateTime(2026));
    await db
        .into(db.bookmarks)
        .insert(BookmarksCompanion.insert(bookId: id, chapter: 0, textOffset: 1, excerpt: 'x', createdAt: DateTime(2026)));
    final audio = File('${repo.storage.recordings.path}/a.wav')..writeAsBytesSync([1]);
    await db
        .into(db.recordings)
        .insert(
          RecordingsCompanion.insert(
            bookId: id,
            chapter: 0,
            rangeStart: 0,
            rangeEnd: 1,
            fileName: 'a.wav',
            durationMs: 1,
            language: 'en',
            createdAt: DateTime(2026), //
          ),
        );
    await repo.delete(await db.select(db.books).getSingle());
    for (final t in <TableInfo>[db.books, db.chapters, db.readingPositions, db.bookmarks, db.readRanges, db.recordings]) {
      expect(await db.select(t).get(), isEmpty, reason: t.actualTableName);
    }
    expect(audio.existsSync(), isFalse);
    expect(repo.storage.books.listSync(), isEmpty);
    expect((await db.watchDays().first)['2026-01-01']!.words, 2);
  });

  test('history can be deleted without losing books', () async {
    final id = (await import()).bookId;
    await db.addDaily('2026-01-01', words: 5);
    await db
        .into(db.alertnessChecks)
        .insert(AlertnessChecksCompanion.insert(bookId: Value(id), rating: 2, mode: 'alert', createdAt: DateTime(2026)));
    await db.deleteHistory();
    expect(await db.watchDays().first, isEmpty);
    expect(await db.select(db.alertnessChecks).get(), isEmpty);
    expect(await db.select(db.books).get(), hasLength(1));
    await db.deleteAll();
    expect(await db.select(db.books).get(), isEmpty);
  });
}
