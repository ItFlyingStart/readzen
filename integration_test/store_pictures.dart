import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:readzen/app.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/providers.dart';
import 'package:readzen/core/settings/prefs.dart';
import 'package:readzen/core/storage.dart';
import 'package:readzen/engines/tts/local_tts.dart';
import 'package:readzen/features/library/book_repository.dart';
import 'package:readzen/features/reader/reader_view.dart';
import 'package:readzen/l10n/app_localizations.dart';

import '../test/epub_fixture.dart';

/// Not a test: shows the screens for the store page, one after another.
/// tool/release/store_pictures.py photographs each at its `SHOT` line.
const _language = String.fromEnvironment('LANGUAGE', defaultValue: 'en');
const _dutch = _language == 'nl';

// Written for these pictures. The other books are only shown as titles from the public domain.
const _title = _dutch ? 'Het stille meer' : 'The Quiet Lake';
const _text = _dutch
    ? [
        'Elke ochtend liep Mara naar het water voordat het dorp wakker werd. Ze nam niets mee, alleen een oud boek dat naar hout en regen rook.',
        'Het meer lag er stil bij. Boven de bergen kwam het eerste licht, zo zacht dat je het pas zag als je even niet keek.',
        'Ze ging op de steiger zitten en las één bladzijde. Niet meer. Daarna keek ze over het water en liet de woorden langzaam bezinken.',
        'Haar grootvader had haar dat geleerd. Een boek is geen berg die je moet beklimmen, zei hij. Het is een pad, en je mag onderweg gaan zitten.',
        'Een reiger landde tussen het riet. Hij stond zo stil dat hij bij de stenen leek te horen. Mara sloeg de bladzijde om en begon opnieuw.',
      ]
    : [
        'Every morning Mara walked to the water before the village woke up. She took nothing with her but an old book that smelled of wood and rain.',
        'The lake lay still. Above the mountains came the first light, so soft that you only saw it when you looked away for a moment.',
        'She sat down on the jetty and read one page. No more than that. Then she looked across the water and let the words settle.',
        'Her grandfather had taught her this. A book is not a mountain you have to climb, he used to say. It is a path, and you may sit down along the way.',
        'A heron landed among the reeds. It stood so still that it seemed to belong to the stones. Mara turned the page and began again.',
      ];
const _others = _dutch
    ? [
        ('Max Havelaar', 'Multatuli', .62),
        ('Eline Vere', 'Louis Couperus', .18),
        ('Camera Obscura', 'Hildebrand', 1.0),
        ('Sara Burgerhart', 'Wolff en Deken', .0),
        ('De kleine Johannes', 'Frederik van Eeden', .35),
      ]
    : [
        ('Walden', 'Henry David Thoreau', .62),
        ('Pride and Prejudice', 'Jane Austen', .18),
        ('Meditations', 'Marcus Aurelius', 1.0),
        ('Moby-Dick', 'Herman Melville', .0),
        ('The Secret Garden', 'F. H. Burnett', .35),
      ];

/// Marks words at a steady pace without sound, as the emulator may have no voice.
class _SilentTts implements LocalTts {
  Completer<bool>? _speaking;
  @override
  Future<List<TtsVoice>> offlineVoices(String language) async => [TtsVoice('natural:0', language, speaker: 0)];
  @override
  Future<int> maxLength(TtsVoice voice) async => 280;
  @override
  void prepare(String text, {required TtsVoice voice, double rate = 1}) {}
  @override
  Future<bool> speak(
    String text, {
    required TtsVoice voice,
    double rate = 1,
    double pitch = 1,
    double volume = 1,
    void Function(int, int)? onWord,
  }) {
    final done = _speaking = Completer<bool>();
    () async {
      for (final m in RegExp(r'\S+').allMatches(text)) {
        if (done.isCompleted) return;
        onWord?.call(m.start, m.end);
        await Future<void>.delayed(const Duration(milliseconds: 280));
      }
      if (!done.isCompleted) done.complete(true);
    }();
    return done.future;
  }

  @override
  Future<void> stop() async {
    if (_speaking?.isCompleted == false) _speaking!.complete(false);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('store pictures', timeout: const Timeout(Duration(minutes: 5)), (tester) async {
    Future<void> frames(int milliseconds) async {
      for (var t = 0; t < milliseconds; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> shot(String name) async {
      await frames(1000);
      debugPrint('SHOT:$name');
      await frames(3000);
    }

    final root = Directory(p.join((await getTemporaryDirectory()).path, 'pictures'));
    if (await root.exists()) await root.delete(recursive: true);
    final storage = AppStorage(root);
    await storage.prepare();
    final db = AppDatabase(NativeDatabase.memory());
    final books = BookRepository(db, storage);
    final now = DateTime.now();
    final body = '<h1>${_dutch ? 'De steiger' : 'The Jetty'}</h1>${[for (var i = 0; i < 12; i++) ..._text].map((t) => '<p>$t</p>').join()}';
    final main = await books.import('main.epub', Stream.value(buildEpub([body], title: _title, language: _language)));
    for (final (i, (title, author, progress)) in _others.indexed) {
      final b = await books.import('$i.epub', Stream.value(buildEpub(['<p>$title. ${_text[i]}</p>'], title: title, language: _language)));
      await (db.update(db.books)..where((t) => t.id.equals(b.bookId))).write(
        BooksCompanion(
          author: Value(author),
          progress: Value(progress),
          openedAt: Value(now.subtract(Duration(days: i + 1))),
        ),
      );
    }
    await (db.update(db.books)..where((t) => t.id.equals(main.bookId))).write(
      BooksCompanion(author: const Value('M. Lindeman'), progress: const Value(.24), openedAt: Value(now)),
    );
    // Four weeks of reading, a little more each week.
    for (var day = 0; day < 28; day++) {
      final date = now.subtract(Duration(days: day)).toIso8601String().substring(0, 10);
      final words = day == 0 ? 860 : 1950 - day * 28 + (day * 37 % 11) * 60;
      await db
          .into(db.dailyProgress)
          .insert(DailyProgressCompanion.insert(date: date, words: Value(words), activeSeconds: Value(words ~/ 3)));
    }

    final container = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(storage),
        prefsProvider.overrideWith(() => PrefsNotifier(Prefs(const {'locale': _language}))),
        ttsProvider.overrideWithValue(_SilentTts()),
      ],
    );
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const ReadZenApp()));
    await frames(1500);
    final router = container.read(routerProvider);

    router.push('/book/${main.bookId}');
    await frames(1500);
    final l = AppLocalizations.of(tester.element(find.byType(ReaderView)));
    await tester.tap(find.byTooltip(l.showControls));
    await frames(600);
    await tester.tap(find.text(l.readingSession));
    await frames(600);
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.byTooltip(l.nextLine));
      await frames(200);
    }
    await shot('1-read');
    await tester.tap(find.text(l.listen));
    await frames(2500);
    await shot('2-listen');
    router.pop();
    await frames(800);

    for (final (name, path) in [
      ('3-retreat', '/retreat/waterfall'),
      ('4-library', '/library'),
      ('5-home', '/'),
      ('6-progress', '/progress'),
      ('7-zen', '/zen'),
    ]) {
      final full = path.startsWith('/retreat');
      full ? unawaited(router.push(path)) : router.go(path);
      await frames(full ? 6000 : 1500);
      await shot(name);
      if (full) router.pop();
      await frames(600);
    }
    await tester.pumpWidget(const SizedBox());
    await frames(300);
    container.dispose();
    await db.close();
    await root.delete(recursive: true);
  });
}
