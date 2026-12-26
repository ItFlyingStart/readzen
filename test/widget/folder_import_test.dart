import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readzen/core/providers.dart';

import '../harness.dart';

void main() {
  for (final (locale, size, text) in [('en', const Size(390, 844), 1.0), ('nl', const Size(360, 640), 2.0)]) {
    testWidgets('folder import, review, strategy and categories: $locale at $text', (tester) async {
      final h = await Harness.start(tester, book: false, locale: locale, size: size, text: text);
      String t(String en, String nl) => locale == 'en' ? en : nl;
      h.folders
        ..add('Work/Long book.txt', utf8.encode('The cat sat on the mat and it was a warm day. ' * 400))
        ..add('Work/Notes.txt', utf8.encode('Not a book.'))
        ..add('Broken.epub', [1, 2]);

      await h.tap(find.text(t('Import', 'Importeren')));
      await h.tap(find.text(t('Whole folder', 'Hele map')));
      expect(find.text(t('3 files found', '3 bestanden gevonden')), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Notes.txt'), 80, scrollable: find.byType(Scrollable).last);
      await h.tap(find.text('Notes.txt'));
      await h.tap(find.text(t('Import 2 books', '2 boeken importeren')));
      // Parsing runs on another isolate, which needs real time.
      for (var i = 0; i < 40 && find.text(t('Import finished', 'Importeren klaar')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      await h.settle();
      expect(find.text(t('1 new book', '1 nieuw boek')), findsOneWidget);
      expect(find.text(t('1 file could not be imported', '1 bestand kon niet worden geïmporteerd')), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Long book'), 80, scrollable: find.byType(Scrollable).last);
      expect(find.textContaining('Work\nZen, 1 × 20 min'), findsOneWidget);

      await h.tap(find.text('Long book'));
      await h.tap(find.text(t('Use this strategy', 'Deze strategie gebruiken')));
      expect(h.container.read(prefsProvider).strategyMinutes(1), 20);
      expect(tester.takeException(), isNull);
      await h.tap(find.text(t('Done', 'Klaar')));

      await h.tap(find.text(t('Library', 'Bibliotheek')));
      await h.tap(find.byTooltip(t('Categories', 'Categorieën')));
      await h.tap(find.byTooltip(t('Rename category', 'Categorie hernoemen')));
      await tester.enterText(find.byType(TextField).last, 'Study');
      await h.tap(find.text(t('Save', 'Opslaan')));
      expect((await h.db.select(h.db.categories).get()).single.name, 'Study');
      expect(tester.takeException(), isNull);
      await h.end();
    });
  }
}
