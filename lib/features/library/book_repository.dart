import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../core/database/database.dart';
import '../../core/storage.dart';
import '../../core/text/blocks.dart';
import '../../core/text/segmentation.dart';
import 'epub_parser.dart';
import 'markup_parsers.dart';
import 'mobi_parser.dart';
import 'txt_parser.dart';

class ImportResult {
  const ImportResult(
    this.bookId, {
    required this.duplicate,
    this.repaired = false,
    this.title = '',
    this.author = '',
    this.subjects = const [],
  });
  final int bookId;
  final bool duplicate;

  /// The book was there already, but this version of the app reads it better.
  final bool repaired;
  final String title;
  final String author;
  final List<String> subjects;
}

typedef _Parser = ParsedBook Function(Uint8List bytes, String title);

ParsedBook _epub(Uint8List b, String title) => parseEpub(b, fallbackTitle: title);
ParsedBook _mobi(Uint8List b, String title) => parseMobi(b, fallbackTitle: title);
ParsedBook _fb2(Uint8List b, String title) => parseFb2(b, fallbackTitle: title);
ParsedBook _html(Uint8List b, String title) => parseHtml(b, fallbackTitle: title);
ParsedBook _txt(Uint8List b, String title) => parseTxt(b, fallbackTitle: title);

/// Endings of files that can be imported. FolderAccess.kt has the same list.
const _parsers = <String, _Parser>{
  '.epub': _epub, '.mobi': _mobi, '.azw': _mobi, '.azw3': _mobi, '.prc': _mobi, //
  '.fb2': _fb2, '.fb2.zip': _fb2, '.fbz': _fb2, '.html': _html, '.htm': _html, '.xhtml': _html, '.txt': _txt,
};

_Parser? _parserFor(String fileName) {
  final name = fileName.toLowerCase();
  return _parsers.entries.where((e) => name.endsWith(e.key)).firstOrNull?.value;
}

/// Finds the text at a place in the chapters [before] back in those [after].
(int, int) movedPlace(List<String> before, List<String> after, int chapter, int offset) {
  final from = chapter.clamp(0, before.length - 1);
  final text = before[from];
  final at = offset.clamp(0, text.length);
  // Nearby chapters first, because short texts may occur more often.
  final near = [for (var i = 0; i < after.length; i++) i]..sort((a, b) => (a - from).abs().compareTo((b - from).abs()));
  for (final length in [80, 25]) {
    final words = text.substring(at, at + length > text.length ? text.length : at + length);
    if (words.trim().length < 4) break;
    for (final i in near) {
      var found = -1;
      for (var x = after[i].indexOf(words); x >= 0; x = after[i].indexOf(words, x + 1)) {
        if (found < 0 || (x - at).abs() < (found - at).abs()) found = x;
      }
      if (found >= 0) return (i, found);
    }
  }
  final i = from.clamp(0, after.length - 1);
  return (i, at.clamp(0, after[i].length));
}

class BookRepository {
  BookRepository(this.db, this.storage);
  final AppDatabase db;
  final AppStorage storage;

  static const maxFile = 150 * 1024 * 1024;

  /// Imports a book from [source]. Either everything is stored or nothing is.
  Future<ImportResult> import(String fileName, Stream<List<int>> source) async {
    final parse = _parserFor(fileName);
    if (parse == null) throw const ImportException(ImportError.unsupported);
    final builder = BytesBuilder(copy: false);
    await for (final c in source) {
      builder.add(c);
      if (builder.length > maxFile) throw const ImportException(ImportError.tooLarge);
    }
    final bytes = builder.takeBytes();
    final title = p
        .basenameWithoutExtension(fileName.replaceFirst(RegExp(r'\.zip$', caseSensitive: false), ''))
        .replaceAll('_', ' ')
        .trim();
    final (hash, book, counts) = await _parseInBackground(bytes, parse, title);

    final existing = await (db.select(db.books)..where((b) => b.contentHash.equals(hash))).getSingleOrNull();
    if (existing != null) return ImportResult(existing.id, duplicate: true, repaired: await _repair(existing, book, counts));

    final staged = Directory(p.join(storage.temp.path, hash));
    final target = Directory(p.join(storage.books.path, hash));
    try {
      if (await target.exists()) await target.delete(recursive: true); // leftover of a removed book
      await Directory(p.join(staged.path, 'images')).create(recursive: true);
      for (final e in book.images.entries) {
        await File(p.join(staged.path, 'images', e.key)).writeAsBytes(e.value);
      }
      if (book.cover != null) await File(p.join(staged.path, 'cover')).writeAsBytes(book.cover!);
      await staged.rename(target.path);
      final id = await db.transaction(() async {
        final id = await db
            .into(db.books)
            .insert(
              BooksCompanion.insert(
                title: book.title.isEmpty ? fileName : book.title,
                author: Value(book.author),
                format: book.format,
                language: Value(book.language),
                contentHash: hash,
                folder: hash,
                hasCover: Value(book.cover != null),
                totalWords: counts.fold(0, (a, b) => a + b),
                importedAt: DateTime.now(),
              ),
            );
        await db.batch((b) => b.insertAll(db.chapters, _rows(id, book, counts)));
        return id;
      });
      return ImportResult(id, duplicate: false, title: book.title, author: book.author, subjects: book.subjects);
    } catch (_) {
      for (final d in [staged, target]) {
        if (await d.exists()) await d.delete(recursive: true);
      }
      throw const ImportException(ImportError.storage);
    }
  }

  /// Stores the chapters again when they are now read differently. The place,
  /// bookmarks, highlights and recordings move along with their text.
  Future<bool> _repair(Book old, ParsedBook book, List<int> counts) async {
    final rows =
        await (db.select(db.chapters)
              ..where((c) => c.bookId.equals(old.id))
              ..orderBy([(c) => OrderingTerm(expression: c.ordinal)]))
            .get();
    final next = book.chapters;
    if (rows.length == next.length && rows.indexed.every((r) => r.$2.content == next[r.$1].text && r.$2.title == next[r.$1].title)) {
      return false;
    }
    final before = [for (final r in rows) r.content], after = [for (final c in next) c.text];
    (int, int) move(int chapter, int offset) => movedPlace(before, after, chapter, offset);
    try {
      final images = Directory(p.join(storage.books.path, old.folder, 'images'));
      await images.create(recursive: true);
      for (final e in book.images.entries) {
        await File(p.join(images.path, e.key)).writeAsBytes(e.value);
      }
      await db.transaction(() async {
        await (db.delete(db.chapters)..where((c) => c.bookId.equals(old.id))).go();
        await db.batch((b) => b.insertAll(db.chapters, _rows(old.id, book, counts)));
        await (db.update(
          db.books,
        )..where((b) => b.id.equals(old.id))).write(BooksCompanion(totalWords: Value(counts.fold(0, (a, b) => a + b))));
        for (final x in await (db.select(db.readingPositions)..where((x) => x.bookId.equals(old.id))).get()) {
          final (chapter, at) = move(x.chapter, x.textOffset);
          await db.update(db.readingPositions).replace(x.copyWith(chapter: chapter, textOffset: at));
        }
        for (final x in await (db.select(db.bookmarks)..where((x) => x.bookId.equals(old.id))).get()) {
          final (chapter, at) = move(x.chapter, x.textOffset);
          await db.update(db.bookmarks).replace(x.copyWith(chapter: chapter, textOffset: at));
        }
        for (final x in await (db.select(db.checkpoints)..where((x) => x.bookId.equals(old.id))).get()) {
          final (chapter, at) = move(x.chapter, x.textOffset);
          await db.update(db.checkpoints).replace(x.copyWith(chapter: chapter, textOffset: at));
        }
        int end(int chapter, int at, int length) => at + length > after[chapter].length ? after[chapter].length : at + length;
        for (final x in await (db.select(db.highlights)..where((x) => x.bookId.equals(old.id))).get()) {
          final (chapter, at) = move(x.chapter, x.rangeStart);
          final to = end(chapter, at, x.rangeEnd - x.rangeStart);
          await db.update(db.highlights).replace(x.copyWith(chapter: chapter, rangeStart: at, rangeEnd: to));
        }
        for (final x in await (db.select(db.recordings)..where((x) => x.bookId.equals(old.id))).get()) {
          final (chapter, at) = move(x.chapter, x.rangeStart);
          final to = end(chapter, at, x.rangeEnd - x.rangeStart);
          await db.update(db.recordings).replace(x.copyWith(chapter: chapter, rangeStart: at, rangeEnd: to));
        }
        for (final x in await (db.select(db.readRanges)..where((x) => x.bookId.equals(old.id))).get()) {
          final (chapter, at) = move(x.chapter, x.rangeStart);
          final to = end(chapter, at, x.rangeEnd - x.rangeStart);
          await db.update(db.readRanges).replace(x.copyWith(chapter: chapter, rangeStart: at, rangeEnd: to));
        }
      });
      return true;
    } catch (_) {
      throw const ImportException(ImportError.storage);
    }
  }

  static List<ChaptersCompanion> _rows(int id, ParsedBook book, List<int> counts) => [
    for (final (i, c) in book.chapters.indexed)
      ChaptersCompanion.insert(
        bookId: id,
        ordinal: i,
        title: Value(c.title),
        content: c.text,
        blocks: encodeBlocks(c.blocks),
        wordCount: counts[i],
      ),
  ];

  static Future<(String, ParsedBook, List<int>)> _parseInBackground(Uint8List bytes, _Parser parse, String title) => Isolate.run(() {
    final book = parse(bytes, title);
    return (sha256.convert(bytes).toString(), book, [for (final c in book.chapters) countWords(c.text)]);
  });

  File coverFile(Book b) => File(p.join(storage.books.path, b.folder, 'cover'));
  String imagePath(Book b, String name) => p.join(storage.books.path, b.folder, 'images', name);

  Future<void> delete(Book book) async {
    final audio = await (db.select(db.recordings)..where((r) => r.bookId.equals(book.id))).get();
    await db.transaction(() async {
      // Daily totals are kept; everything tied to the book goes.
      await (db.delete(
        db.preferences,
      )..where((x) => x.key.isIn(['reader:${book.id}', 'focus:${book.id}', 'sprint:${book.id}', 'strategy:${book.id}']))).go();
      await (db.delete(db.books)..where((b) => b.id.equals(book.id))).go();
    });
    final dir = Directory(p.join(storage.books.path, book.folder));
    if (await dir.exists()) await dir.delete(recursive: true);
    for (final r in audio) {
      final f = File(p.join(storage.recordings.path, r.fileName));
      if (await f.exists()) await f.delete();
    }
  }
}
