import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readzen/core/theme/app_theme.dart';
import 'package:readzen/features/zen/retreats.dart';

import '../harness.dart';

/// Set SCREENSHOTS to a folder to also save every screen as a picture.
final _folder = Platform.environment['SCREENSHOTS'];

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (x > y ? x + 0.05 : y + 0.05) / (x > y ? y + 0.05 : x + 0.05);
}

void main() {
  setUpAll(() async {
    for (final f in [Fonts.ui, Fonts.book]) {
      await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$f.ttf'))).load();
    }
    await (FontLoader(Fonts.book)..addFont(rootBundle.load('assets/fonts/Lora-Italic.ttf'))).load();
    final icons = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) await (FontLoader('MaterialIcons')..addFont(icons.readAsBytes().then(ByteData.sublistView))).load();
  });

  test('text colours are readable on every surface', () {
    for (final b in Brightness.values) {
      final c = appTheme(b).colorScheme;
      for (final back in [c.surface, c.surfaceContainer, c.surfaceContainerHighest]) {
        for (final front in [c.onSurface, c.onSurfaceVariant, c.primary, c.secondary]) {
          expect(_contrast(front, back), greaterThan(4.5), reason: '$b $front on $back');
        }
      }
      expect(_contrast(c.onPrimary, c.primary), greaterThan(4.5));
      expect(_contrast(c.onPrimaryContainer, c.primaryContainer), greaterThan(4.5));
    }
    for (final p in ReaderPalette.all.values) {
      expect(_contrast(p.text, p.background), greaterThan(7));
      expect(_contrast(p.text, p.highlight), greaterThan(4.5));
    }
  });

  test('books use real italic letters', () async {
    final fonts = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final book = fonts.singleWhere((f) => f['family'] == Fonts.book)['fonts'] as List;
    expect(book, containsOnce(equals({'asset': 'assets/fonts/Lora-Italic.ttf', 'style': 'italic'})));

    // Slanted upright letters keep their width. Real italic letters do not.
    double width(FontStyle style, FontWeight weight) {
      final p = TextPainter(
        text: TextSpan(
          text: 'The quiet lake',
          style: TextStyle(fontFamily: Fonts.book, fontSize: 40, fontStyle: style, fontWeight: weight),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      addTearDown(p.dispose);
      return p.width;
    }

    for (final w in [FontWeight.w400, FontWeight.w700]) {
      expect(width(FontStyle.italic, w), isNot(closeTo(width(FontStyle.normal, w), 1)));
    }
    expect(width(FontStyle.italic, FontWeight.w700), greaterThan(width(FontStyle.italic, FontWeight.w400)));
  });

  test('every retreat has both pictures and its sound', () {
    expect(Retreat.all, hasLength(6));
    for (final r in Retreat.all) {
      for (final f in [r.image, r.card, r.sound.asset]) {
        expect(File(f).existsSync(), isTrue, reason: f);
      }
    }
  });

  for (final (name, theme, locale, size, text) in [
    ('dark', 'dark', 'en', const Size(390, 844), 1.0),
    ('light', 'light', 'nl', const Size(390, 844), 1.0),
    ('large', 'dark', 'nl', const Size(360, 640), 2.0),
    ('wide', 'light', 'en', const Size(844, 390), 1.0),
  ]) {
    testWidgets('screens are readable and easy to tap: $name', (tester) async {
      final semantics = tester.ensureSemantics();
      final h = await Harness.start(
        tester,
        locale: locale,
        size: size,
        text: text,
        prefs: {
          'theme': theme,
          if (theme == 'light') 'reader': {'palette': 'paper'},
        },
      );
      Future<void> look(String screen) async {
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e, onError: (_, _) {});
          }
        });
        await h.settle();
        expect(tester.takeException(), isNull, reason: screen);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: screen);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline), reason: screen);
        if (_folder == null) return;
        await tester.runAsync(() async {
          final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
          final image = await layer.toImage(Offset.zero & size, pixelRatio: 1);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('$_folder/${name}_$screen.png').writeAsBytes(png!.buffer.asUint8List());
          image.dispose();
        });
      }

      await look('home_new');
      await h.go('/book/1');
      await look('reader');
      await h.back();
      await look('home');
      for (final s in ['library', 'zen', 'progress']) {
        h.open('/$s');
        await h.settle();
        await look(s);
      }
      for (final (screen, path) in [
        ('settings', '/settings'),
        ('retreat', '/retreat/lake'),
        ('breathing', '/break/breathing'),
        ('speak', '/speak/1/0/4/200'),
      ]) {
        await h.go(path);
        await look(screen);
        await h.back();
      }
      semantics.dispose();
      await h.end();
    });
  }
}
