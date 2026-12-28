import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/text/segmentation.dart';
import 'package:readzen/features/goals/reading_tracker.dart';
import 'package:readzen/features/reader/book_search.dart';

import '../fakes.dart';

BooksCompanion _book() =>
    BooksCompanion.insert(title: 'A', format: 'txt', contentHash: 'h', folder: 'h', totalWords: 1, importedAt: DateTime(2026));

void main() {
  group('search', () {
    List<String> find(String text, String query) => [
      for (final h in searchBook([(chapter: 0, title: null, text: text)], query)) h.match,
    ];

    test('ignores capitals, accents, kinds of quotes and line breaks', () {
      const text = 'Alice’s café was well-known. “Oh\ndear!” said the CAFE owner.';
      expect(find(text, "alice's"), ['Alice’s']);
      expect(find(text, 'cafe'), ['café', 'CAFE']);
      expect(find(text, '"oh dear'), ['“Oh dear']);
      expect(find(text, 'well-known. '), ['well-known.']);
      expect(find(text, 'a.b'), isEmpty); // signs are only signs
      expect(find(text, 'x'), isEmpty);
      expect(find('1 (one) [two] \\ end', '(one) ['), ['(one) [']);
      expect(find('İstanbul and more words', 'more'), ['more']);
    });

    test('shows whole words around a find, and stops in time', () {
      final hit = searchBook([(chapter: 3, title: 'T', text: '${'word ' * 50}needle${' word' * 50}')], 'needle').single;
      expect((hit.chapter, hit.title), (3, 'T'));
      expect(hit.before, matches(r'^…(word )+$'));
      expect(hit.after, matches(r'^( word)+…$'));
      expect(searchBook([(chapter: 0, title: null, text: 'ab ' * 5000)], 'ab'), hasLength(200));
    });
  });

  test('a library of the first version gets highlights and keeps its books', () async {
    final dir = await Directory.systemTemp.createTemp('readzen_v1');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    final old = AppDatabase(NativeDatabase(file));
    final id = await old.into(old.books).insert(_book());
    await old
        .into(old.bookmarks)
        .insert(BookmarksCompanion.insert(bookId: id, chapter: 0, textOffset: 3, excerpt: 'x', createdAt: DateTime(2026)));
    await old.customStatement('DROP TABLE highlights');
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    expect((await db.select(db.books).get()).single.title, 'A');
    expect((await db.select(db.bookmarks).get()).single.textOffset, 3);
    await db.addHighlight(id, 0, const TextSpanRange(1, 4), 'abcdefgh');
    expect((await db.select(db.highlights).get()).single.excerpt, 'bcd');
  });

  test('marks that touch become one, others stay, and all go with the book', () async {
    final db = memoryDb();
    addTearDown(db.close);
    final id = await db.into(db.books).insert(_book());
    const text = 'abcdefghijklmnopqrstuvwxyz';
    await db.addHighlight(id, 0, const TextSpanRange(2, 5), text);
    await db.addHighlight(id, 0, const TextSpanRange(10, 12), text);
    await db.addHighlight(id, 1, const TextSpanRange(3, 6), text);
    await db.addHighlight(id, 0, const TextSpanRange(4, 8), text);
    final rows = await db.select(db.highlights).get();
    expect({for (final h in rows) (h.chapter, h.excerpt)}, {(0, 'cdefgh'), (0, 'kl'), (1, 'def')});
    await db.delete(db.books).go();
    expect(await db.select(db.highlights).get(), isEmpty);
  });

  test('reading by scrolling counts, also from where the lens was put down', () {
    var now = Duration.zero;
    var words = 0;
    final t = ReadingTracker(activeTime: () => now, onRead: (_, n) => words += n)..openChapter([for (var i = 0; i < 400; i++) i * 5]);
    t.lensAt(const TextSpanRange(0, 50), sequential: false);
    now = const Duration(seconds: 40);
    t.visible(const TextSpanRange(0, 500)); // the first moment of scrolling
    t.visible(const TextSpanRange(500, 1000));
    expect(words, 100);
    now = const Duration(milliseconds: 40500);
    t.visible(const TextSpanRange(1000, 1500)); // too fast to have been read
    expect(words, 100);
  });

  test('turning a page counts the page, and the end of a chapter its last page', () {
    var now = Duration.zero;
    var words = 0;
    final t = ReadingTracker(activeTime: () => now, onRead: (_, n) => words += n)..openChapter([for (var i = 0; i < 400; i++) i * 5]);
    const a = TextSpanRange(0, 500), b = TextSpanRange(500, 1000);
    t.lensAt(const TextSpanRange(0, 50), sequential: false); // put down, not moved
    now = const Duration(seconds: 40);
    t
      ..visible(a)
      ..visible(b);
    expect(words, 100);
    now = const Duration(seconds: 80);
    t.finish(b);
    expect(words, 200);
    t.openChapter([for (var i = 0; i < 400; i++) i * 5]);
    t.lensAt(const TextSpanRange(0, 50), sequential: false); // a chapter of one page
    now = const Duration(seconds: 120);
    t.finish(a);
    expect(words, 300);
  });

  test('lines read with the lens are not counted again when scrolling away', () {
    var now = Duration.zero;
    var words = 0;
    final t = ReadingTracker(activeTime: () => now, onRead: (_, n) => words += n)..openChapter([for (var i = 0; i < 400; i++) i * 5]);
    t.lensAt(const TextSpanRange(0, 50), sequential: false);
    now = const Duration(seconds: 5);
    t.lensAt(const TextSpanRange(50, 100), sequential: true);
    expect(words, 10);
    now = const Duration(seconds: 30);
    t.visible(const TextSpanRange(0, 500));
    t.visible(const TextSpanRange(50, 550));
    expect(words, 10);
  });
}
