import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/text/blocks.dart';
import 'package:readzen/features/library/epub_parser.dart';
import 'package:readzen/features/reader/chapter_layout.dart';

import '../epub_fixture.dart';

final corpus = {
  'styled':
      '<h1>A heading that is long enough to wrap on a phone</h1>'
      '<p>Some <b>bold words</b> and <i>italic words</i> in a paragraph that wraps over several lines, with one line<br/>break inside.</p>'
      '<blockquote><p>A quotation that is indented and also wraps over more than a line of text.</p></blockquote><hr/>'
      '<ul><li>first item with some more words so that it wraps too</li><li>second</li></ul>',
  'dutch': '<p>${'De reünie was één groot succes, zo’n feest zie je niet vaak. ' * 6}</p>',
  'mixed': '<p>${'שלום עולם זה משפט ארוך ' * 8}</p><p>${'English with שלום inside it. ' * 8}</p><p>${'日本語の文章です。' * 12}</p>',
  'emoji': '<p>${'Reading 😀 is 👩‍👩‍👧 fun cafe\u0301. ' * 12}</p>',
  'unbroken': '<p>${'x' * 400}</p><p>end</p>',
};

ChapterLayout layout(ParsedChapter c, double width, double size, [double scale = 1]) => ChapterLayout(
  text: c.text,
  source: c.blocks,
  width: width,
  typography: ReaderTypography(fontSize: size, scaler: TextScaler.linear(scale)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  corpus.forEach((name, body) {
    final c = parseEpub(buildEpub([body])).chapters.single;
    test('$name: lines cover all text, in order, without gaps', () {
      for (final (w, s) in [(390.0, 18.0), (844.0, 18.0), (320.0, 40.0)]) {
        final l = layout(c, w, s);
        for (final b in l.blocks.where((b) => b.painter != null)) {
          final lines = l.lines.sublist(b.firstLine, b.firstLine + b.lineCount);
          expect(lines.first.start, b.block.start);
          expect(lines.last.end, b.block.end);
          for (var i = 1; i < lines.length; i++) {
            expect(lines[i].start, lines[i - 1].end);
            expect(lines[i].end, greaterThan(lines[i].start), reason: 'empty line in $name');
            expect(lines[i].top, closeTo(lines[i - 1].bottom, 0.01));
          }
        }
      }
    });

    test('$name: pages hold every line once, whole, and fit', () {
      for (final (w, s, height) in [(390.0, 18.0, 300.0), (844.0, 18.0, 120.0), (320.0, 40.0, 500.0)]) {
        final l = layout(c, w, s);
        final pages = l.pages(height);
        var next = 0;
        for (final (top, bottom) in pages) {
          expect(bottom - top, lessThanOrEqualTo(height));
          final on = l.linesBetween(top, bottom);
          if (on == null) continue;
          expect(on.$1, next);
          next = on.$2 + 1;
        }
        expect(next, l.lines.length);
      }
    });

    test('$name: a position survives font, width and scale changes', () {
      final a = layout(c, 390, 18);
      final others = [layout(c, 844, 18), layout(c, 390, 32), layout(c, 390, 18, 2)];
      for (final line in a.lines) {
        final anchor = line.start;
        for (final o in others) {
          final l = o.lines[o.lineAtOffset(anchor)];
          expect(anchor >= l.start && anchor < l.end, isTrue);
          expect(o.lineAtY((l.top + l.bottom) / 2), o.lineAtOffset(anchor));
        }
        expect(a.lineAtOffset(a.lines[a.lineAtOffset(anchor)].start), a.lines.indexOf(line));
      }
    });
  });

  test('hit testing returns the offset that was painted there', () {
    final c = parseEpub(buildEpub([corpus['styled']!])).chapters.single;
    final l = layout(c, 390, 18);
    for (final line in l.lines) {
      final o = l.offsetAt(Offset(24, (line.top + line.bottom) / 2))!;
      expect(o >= line.start && o <= line.end, isTrue);
    }
  });

  test('a very long chapter lays out in reasonable time', () {
    final c = parseEpub(buildEpub([('<p>${'A sentence of ordinary length for testing. ' * 8}</p>') * 1200])).chapters.single;
    expect(c.text.length, greaterThan(400000));
    final w = Stopwatch()..start();
    final l = layout(c, 390, 18);
    // ignore: avoid_print
    print('layout ${c.text.length} chars, ${l.lines.length} lines: ${w.elapsedMilliseconds} ms');
    expect(w.elapsedMilliseconds, lessThan(5000));
  });
}
