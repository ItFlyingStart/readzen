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
import 'txt_parser.dart';

class ImportResult {
  const ImportResult(this.bookId, {required this.duplicate, this.title = '', this.author = '', this.subjects = const []});
  final int bookId;
  final bool duplicate;
  final String title;
  final String author;
  final List<String> subjects;
}

class BookRepository {
  BookRepository(this.db, this.storage);
  final AppDatabase db;
  final AppStorage storage;

  static const maxFile = 150 * 1024 * 1024;

  /// Imports a book from [source]. Either everything is stored or nothing is.
  Future<ImportResult> import(String fileName, Stream<List<int>> source) async {
    final ext = p.extension(fileName).toLowerCase();
    if (ext != '.epub' && ext != '.txt') throw const ImportException(ImportError.unsupported);
    final builder = BytesBuilder(copy: false);
    await for (final c in source) {
      builder.add(c);
      if (builder.length > maxFile) throw const ImportException(ImportError.tooLarge);
    }
    final bytes = builder.takeBytes();
    final title = p.basenameWithoutExtension(fileName).replaceAll('_', ' ').trim();
    final (hash, book, counts) = await _parseInBackground(bytes, ext, title);

    final existing = await (db.select(db.books)..where((b) => b.contentHash.equals(hash))).getSingleOrNull();
    if (existing != null) return ImportResult(existing.id, duplicate: true);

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
        await db.batch(
          (b) => b.insertAll(db.chapters, [
            for (final (i, c) in book.chapters.indexed)
              ChaptersCompanion.insert(
                bookId: id,
                ordinal: i,
                title: Value(c.title),
                content: c.text,
                blocks: encodeBlocks(c.blocks),
                wordCount: counts[i],
              ),
          ]),
        );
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

  static Future<(String, ParsedBook, List<int>)> _parseInBackground(Uint8List bytes, String ext, String title) => Isolate.run(() {
    final book = ext == '.epub' ? parseEpub(bytes, fallbackTitle: title) : parseTxt(bytes, fallbackTitle: title);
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
