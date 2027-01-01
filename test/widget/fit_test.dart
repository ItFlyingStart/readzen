import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../harness.dart';

void main() {
  for (final (name, locale, size, text) in [
    ('English', 'en', const Size(390, 844), 1.0),
    ('Dutch', 'nl', const Size(390, 844), 1.0),
    ('Dutch, 200% text, small phone', 'nl', const Size(360, 640), 2.0),
    ('English, landscape, 130% text', 'en', const Size(844, 390), 1.3),
  ]) {
    testWidgets('every screen fits: $name', (tester) async {
      final h = await Harness.start(tester, locale: locale, size: size, text: text);
      for (final path in [
        '/library', '/zen', '/progress', '/settings', '/book/1', '/break/eyeRest', '/break/eyesClosed', '/break/breathing', //
        '/retreat/garden', '/speak/1/0/4/200',
        '/course', '/course/lesson/start', '/course/exercise', '/course/exercise?lesson=preview', '/course/exercise?lesson=goal',
      ]) {
        await h.go(path);
        expect(tester.takeException(), isNull, reason: path);
        final lists = find.byType(Scrollable);
        if (lists.evaluate().isNotEmpty) {
          await tester.drag(lists.last, const Offset(0, -600), warnIfMissed: false);
          await h.settle();
          expect(tester.takeException(), isNull, reason: 'scrolled $path');
        }
      }
      await h.end();
    });
  }
}
