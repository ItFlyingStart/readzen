import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/storage.dart';
import 'package:readzen/core/text/blocks.dart';
import 'package:readzen/features/library/book_repository.dart';
import 'package:readzen/features/library/categories.dart';
import 'package:readzen/features/library/folder_import.dart';
import 'package:readzen/features/library/reading_strategy.dart';
import 'package:readzen/features/reader/reader_controller.dart' show ReadingMode;

import '../epub_fixture.dart';
import '../fakes.dart';

String? suggest(String title, {String author = 'Jan de Vries', List<String> subjects = const [], List<String> folders = const [], String root = ''}) =>
    suggestCategory(title: title, author: author, subjects: subjects, folders: folders, root: root, genreName: (g) => g.name);

void main() {
  group('categories', () {
    test('the user\'s own subfolder wins over the genre in the file', () {
      expect(suggest('A', subjects: ['Fantasy'], folders: ['Holiday_reads']), 'Holiday reads');
      expect(suggest('A', folders: ['Books', 'Work']), 'Work');
    });

    test('author and title folders are not categories', () {
      expect(suggest('Het Pad', folders: ['Jan de Vries', 'Het Pad (12)'], subjects: ['Fantasy']), 'fantasy');
      expect(suggest('Het Pad', folders: ['Vries, Jan de']), isNull);
    });

    test('reads English and Dutch subjects', () {
      for (final (s, g) in [
        ('Whaling -- History -- Fiction', 'fiction'), ('Science Fiction', 'scienceFiction'), ('Geschiedenis', 'history'), //
        ('Computer programming', 'technology'), ('Kinderboeken', 'children'), ('Nonfiction; Economics', 'business'), ('Poëzie', 'poetry'),
      ]) {
        expect(suggest('A', subjects: [s]), g, reason: s);
      }
    });

    test('titles count only when clear, and generic folders never', () {
      expect(suggest('The Secret History'), isNull);
      expect(suggest('The Vegetarian Cookbook'), 'cooking');
      expect(suggest('A', root: 'Download'), isNull);
      expect(suggest('A', root: 'Study'), 'Study');
    });

    test('category names in both languages keep their genre', () {
      for (final f in ['en', 'nl']) {
        final arb = jsonDecode(File('lib/l10n/app_$f.arb').readAsStringSync()) as Map<String, dynamic>;
        for (final g in Genre.values) {
          final label = arb['genre${g.name[0].toUpperCase()}${g.name.substring(1)}'] as String;
          expect(genreOf(label), g, reason: label);
        }
      }
    });
  });

  group('strategy', () {
    test('fits length, difficulty and subject', () {
      final story = suggestStrategy(totalWords: 40000, lix: 30, genre: Genre.fiction)!;
      expect((story.mode, story.difficulty, story.days), (ReadingMode.zen, Difficulty.easy, 10));
      expect(suggestStrategy(totalWords: 150000, lix: 40)!.mode, ReadingMode.alert);
      expect(suggestStrategy(totalWords: 40000, lix: 60)!.mode, ReadingMode.training);
      expect(suggestStrategy(totalWords: 40000, lix: 30, genre: Genre.science)!.mode, ReadingMode.training);
      expect(suggestStrategy(totalWords: 300), isNull);
      expect(suggestStrategy(totalWords: 40000, progress: 1), isNull);
      expect(suggestStrategy(totalWords: 40000, progress: 0.5, lix: 30)!.days, 5);
    });

    test('uses the reader\'s own pace once there is enough reading', () {
      ReadingSession s(int seconds, int words) =>
          ReadingSession(id: 1, mode: 'zen', startedAt: DateTime(2026), endedAt: DateTime(2026), activeSeconds: seconds, estimatedWords: words);
      expect(personalPace([s(300, 100)]), 200);
      expect(personalPace([s(600, 1500), s(600, 1500)]), 150);
    });

    test('readability separates simple from demanding text', () {
      final easy = readability('The cat sat on the mat. It was a hot day. ' * 20)!;
      final hard = readability('Institutional considerations regarding international environmental legislation necessarily presuppose comprehensive understanding of administrative responsibilities. ' * 20)!;
      expect(easy, lessThan(35));
      expect(hard, greaterThan(50));
      expect(readability('短い文章です。' * 100), isNull);
      expect(readability('Too short.'), isNull);
    });
  });

  group('folder', () {
    late AppDatabase db;
    late Directory dir;
    late AppStorage storage;
    late FakeFolders folders;
    late FolderImporter importer;
    setUp(() async {
      db = memoryDb();
      dir = await Directory.systemTemp.createTemp('readzen_fi');
      storage = AppStorage(dir);
      await storage.prepare();
      folders = FakeFolders();
      importer = FolderImporter(
        access: folders,
        repository: BookRepository(db, storage),
        storage: storage,
        genreName: (g) => g.name,
        other: 'Other',
      );
    });
    tearDown(() async {
      await db.close();
      await dir.delete(recursive: true);
    });
    Future<Map<String, String?>> shelf() async {
      final names = {for (final c in await db.select(db.categories).get()) c.id: c.name};
      return {for (final b in await db.select(db.books).get()) b.title: names[b.categoryId]};
    }

    test('imports good files, reports bad ones and shares categories', () async {
      await db.categoryNamed('work');
      folders
        ..add('One.txt', utf8.encode('Some text.'))
        ..add('Work/Two.txt', utf8.encode('Other text.'))
        ..add('Work/Copy.txt', utf8.encode('Other text.'))
        ..add('Broken.epub', [1, 2, 3])
        ..add('Three.epub', buildEpub(['<p>x</p>'], title: 'Three', subjects: ['Fantasy']));
      final seen = <int>[];
      final r = await importer.run(folders.folder!, folders.folder!.files, (i, _) => seen.add(i));
      expect((r.imported.length, r.duplicates), (3, 1));
      expect(r.failed.single, ('Broken.epub', ImportError.malformed));
      expect(seen, [0, 1, 2, 3, 4]);
      expect(await shelf(), {'One': 'Other', 'Two': 'work', 'Three': 'fantasy'});
      expect(storage.temp.listSync(), isEmpty);
    });

    test('importing again keeps a category the user changed', () async {
      folders.add('Work/Two.txt', utf8.encode('Other text.'));
      Future<void> run() => importer.run(folders.folder!, folders.folder!.files, (_, _) {});
      await run();
      await db.assignCategory(1, 'Mine');
      await run();
      expect(await shelf(), {'Two': 'Mine'});
    });

    test('stopping keeps what was imported', () async {
      folders
        ..add('One.txt', utf8.encode('Some text.'))
        ..add('Two.txt', utf8.encode('Other text.'));
      final r = await importer.run(folders.folder!, folders.folder!.files, (_, _) => importer.cancel());
      expect(r.imported, hasLength(1));
    });

    test('categories can be renamed, merged and deleted without losing books', () async {
      folders
        ..add('A/One.txt', utf8.encode('Some text.'))
        ..add('B/Two.txt', utf8.encode('Other text.'));
      await importer.run(folders.folder!, folders.folder!.files, (_, _) {});
      Future<Category> named(String n) => (db.select(db.categories)..where((c) => c.name.equals(n))).getSingle();
      await db.renameCategory(await named('A'), 'New');
      await db.renameCategory(await named('B'), 'new');
      expect(await shelf(), {'One': 'New', 'Two': 'New'});
      await db.deleteCategory(await named('New'));
      expect(await shelf(), {'One': null, 'Two': null});
    });
  });
}
