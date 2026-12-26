import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/storage.dart';
import 'package:readzen/core/text/blocks.dart';
import 'package:readzen/features/library/book_repository.dart';
import 'package:readzen/features/library/markup_parsers.dart';
import 'package:readzen/features/library/mobi_parser.dart';

import '../fakes.dart';
import '../mobi_fixture.dart';

Matcher fails(ImportError e) => throwsA(isA<ImportException>().having((x) => x.error, 'error', e));

/// Text a link leads to.
String target(ParsedBook b, InlineSpan s) {
  final [chapter, offset] = s.link!.split(':').map(int.parse).toList();
  return b.chapters[chapter].text.substring(offset).split('\n').first;
}

Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));

final story = '<html><head><guide></guide></head><body><p>See <a filepos={link:two}>the end</a> of the path.</p>'
    '<img recindex="00001" alt="Hill"/><mbp:pagebreak/>{at:one}<h1>First</h1><p>Één <b>bold</b> café on the way to the lake.</p>'
    '${'<p>The path goes on and on beside the water, and the birds are quiet.</p>' * 90}'
    '<mbp:pagebreak/>{at:two}<h1>Second</h1><p>The <i>end</i>.</p></body></html>';

final fb2 = '''<?xml version="1.0" encoding="utf-8"?>
<FictionBook xmlns="http://www.gribuser.ru/xml/fictionbook/2.0" xmlns:l="http://www.w3.org/1999/xlink">
<description><title-info><genre>sf_space</genre><author><first-name>Ann</first-name><last-name>Writer</last-name></author>
<book-title>Far &amp; Near</book-title><coverpage><image l:href="#c.png"/></coverpage><lang>en</lang></title-info></description>
<body><title><p>Far</p><p>Near</p></title>
<section><title><p>One</p></title><p>It was <emphasis>very</emphasis> quiet<a l:href="#n1" type="note">[1]</a>.</p><image l:href="#c.png"/></section>
<section><title><p>Two</p></title><poem><stanza><v>First line</v><v>second line</v></stanza></poem><p>1 &lt; 2</p></section></body>
<body name="notes"><section id="n1"><title><p>1</p></title><p>A note.</p></section></body>
<binary id="c.png" content-type="image/png">${base64.encode(onePixel)}</binary></FictionBook>''';

void main() {
  group('Kindle, older format', () {
    for (final packing in Packing.values) {
      test('reads text, chapters, links and pictures (${packing.name})', () {
        final b = parseMobi(
          buildMobi(story, packing: packing, tails: packing != Packing.none, subjects: ['Travel'], contents: {'one': 'Chapter one', 'two': 'Chapter two'}),
        );
        expect((b.title, b.author, b.language, b.format), ('The Quiet Path', 'A. Writer', 'nl', 'mobi'));
        expect(b.subjects, ['Travel']);
        expect([for (final c in b.chapters) c.title], [null, 'Chapter one', 'Chapter two']);
        expect(b.chapters[0].text, 'See the end of the path.');
        expect(target(b, b.chapters[0].blocks.first.spans.single), 'Second');
        expect(b.chapters[0].blocks.last.type, BlockType.image);
        expect(b.images.values.single, onePixel);
        expect(b.cover, onePixel);
        expect(b.chapters[1].text, startsWith('First\nÉén bold café on the way to the lake.\nThe path goes on'));
        expect('birds are quiet.'.allMatches(b.chapters[1].text).length, 90);
        expect(b.chapters[2].text, 'Second\nThe end.');
      });
    }

    test('reads Windows text and several authors', () {
      final b = parseMobi(buildMobi('<p>Één café</p>', title: 'Café', latin: true, authors: ['A. Één', 'B. Two']));
      expect((b.title, b.author, b.chapters.single.text), ('Café', 'A. Één, B. Two', 'Één café'));
    });

    test('divides a book without page breaks at its headings', () {
      final b = parseMobi(buildMobi('<h1>One</h1><p>A.</p><p>B.</p><h1>Two</h1><p>C <a filepos={link:x}>up</a>.</p>'.replaceFirst('<p>B', '{at:x}<p>B')));
      expect([for (final c in b.chapters) c.text], ['One\nA.\nB.', 'Two\nC up.']);
      expect(target(b, b.chapters[1].blocks.last.spans.single), 'B.');
      for (final c in b.chapters) {
        for (final x in c.blocks) {
          expect(c.text.substring(x.start, x.end), isNot(contains('\n')));
        }
      }
    });
  });

  for (final packing in Packing.values) {
    test('Kindle, newer format: joins pages, links, pictures and contents (${packing.name})', () {
      final b = parseMobi(
        buildAzw3(
          [
            ['<h1>Start</h1><p>Go to <a href="kindle:pos:fid:0002:off:000000000F">the last part</a>.</p>', '<p>Één more.</p>'],
            ['<h1>Finish</h1><p>Done.</p><img src="kindle:embed:0001?mime=image/png" alt="Hill"/>'],
          ],
          packing: packing,
          contents: {'Opening': (0, 0), 'Closing': (2, 0)},
        ),
      );
      expect((b.title, b.author, b.language, b.format), ('The New Path', 'A. Writer', 'en', 'azw3'));
      expect([for (final c in b.chapters) c.title], ['Opening', 'Closing']);
      expect(b.chapters[0].text, 'Start\nGo to the last part.\nÉén more.');
      expect(target(b, b.chapters[0].blocks[1].spans.single), 'Done.');
      expect(b.chapters[1].text, 'Finish\nDone.');
      expect([b.images.values.single, b.cover], [onePixel, onePixel]);
    });
  }

  test('Kindle: refuses protected, foreign and damaged files', () {
    final good = buildMobi(story);
    expect(() => parseMobi(buildMobi(story, drm: true)), fails(ImportError.drm));
    expect(() => parseMobi(bytes('x' * 200)), fails(ImportError.unsupported));
    expect(() => parseMobi(Uint8List(10)), fails(ImportError.malformed));
    // Whatever is cut off or changed, the only failure is a clear refusal.
    for (final file in [good, buildMobi(story, packing: Packing.huffman), buildAzw3([['<p>One</p>'], ['<p>Two</p>']])]) {
      for (var i = 0; i < 400; i++) {
        final d = Uint8List.fromList(i.isEven ? file.sublist(0, file.length * i ~/ 400) : file);
        if (i.isOdd) d[(i * 7919) % d.length] ^= 0xFF;
        try {
          parseMobi(d);
        } on ImportException catch (_) {}
      }
    }
  });

  test('FB2: reads chapters, notes, verse, details and cover', () {
    final zipped = Uint8List.fromList(ZipEncoder().encode(Archive()..addFile(ArchiveFile.bytes('book.fb2', utf8.encode(fb2)))));
    for (final d in [bytes(fb2), zipped]) {
      final b = parseFb2(d);
      expect((b.title, b.author, b.language), ('Far & Near', 'Ann Writer', 'en'));
      expect(b.subjects, ['Science fiction']);
      expect([for (final c in b.chapters) c.text], ['Far Near', 'One\nIt was very quiet[1].', 'Two\nFirst line\nsecond line\n1 < 2', '1\nA note.']);
      final spans = b.chapters[1].blocks[1].spans;
      expect(spans.first.italic, isTrue);
      expect(target(b, spans.last), '1');
      expect([b.images.values.single, b.cover], [onePixel, onePixel]);
    }
    final russian = '<?xml version="1.0" encoding="windows-1251"?><FictionBook><body><section><p>'.codeUnits;
    final d = Uint8List.fromList([...russian, 0xCF, 0xF3, 0xF2, 0xFC, ...'</p></section></body></FictionBook>'.codeUnits]);
    expect(parseFb2(d, fallbackTitle: 'File').chapters.single.text, 'Путь');
    expect(() => parseFb2(bytes('<x/>')), fails(ImportError.unsupported));
    expect(() => parseFb2(bytes('<FictionBook><body>')), fails(ImportError.malformed));
  });

  test('HTML: reads a page, its headings and its own links', () {
    final b = parseHtml(
      bytes('<html lang="nl-NL"><head><title>Het pad</title><meta name="Author" content="A. Writer"></head><body><h1>Een</h1>'
          '<p>Naar <a href="#t">twee</a> <a href="https://example.com">weg</a></p><script>x()</script><h2 id="t">Twee</h2><p>Klaar</p></body></html>'),
    );
    expect((b.title, b.author, b.language), ('Het pad', 'A. Writer', 'nl'));
    expect([for (final c in b.chapters) c.text], ['Een\nNaar twee weg', 'Twee\nKlaar']);
    expect(target(b, b.chapters[0].blocks[1].spans.single), 'Twee');
    expect(() => parseHtml(bytes('<html><body></body></html>')), fails(ImportError.empty));
    expect(() => parseHtml(Uint8List.fromList([1, 0, 2])), fails(ImportError.unsupported));
  });

  test('every format can be imported under its usual names', () async {
    final folder = await Directory.systemTemp.createTemp('formats');
    addTearDown(() => folder.delete(recursive: true));
    final db = memoryDb();
    addTearDown(db.close);
    final storage = AppStorage(folder);
    await storage.prepare();
    final repository = BookRepository(db, storage);
    final files = {
      'Old_book.mobi': buildMobi(story, contents: {'one': 'Chapter one', 'two': 'Chapter two'}),
      'Older.PRC': buildMobi(story, title: 'Older', packing: Packing.none),
      'New.azw3': buildAzw3([['<h1>Start</h1><p>One page.</p>'], ['<p>Another page.</p>']]),
      'Store.azw': buildMobi(story, title: 'Store', packing: Packing.huffman),
      'Far.fb2': bytes(fb2),
      'Zip.fb2.zip': Uint8List.fromList(
        ZipEncoder().encode(Archive()..addFile(ArchiveFile.bytes('b.fb2', utf8.encode(fb2.replaceFirst(RegExp('<book-title>.*</book-title>'), ''))))),
      ),
      'Page.html': bytes('<h1>Page</h1><p>Words on a page.</p>'),
    };
    final samples = Platform.environment['SAMPLES'];
    for (final MapEntry(:key, :value) in files.entries) {
      if (samples != null) File('$samples/$key').writeAsBytesSync(value);
      expect((await repository.import(key, Stream.value(value))).duplicate, isFalse, reason: key);
    }
    final books = await db.select(db.books).get();
    expect([for (final b in books) b.title], ['The Quiet Path', 'Older', 'The New Path', 'Store', 'Far & Near', 'Zip', 'Page']);
    expect(books.every((b) => b.totalWords > 0), isTrue);
    await expectLater(repository.import('a.pdf', Stream.value([1])), fails(ImportError.unsupported));
    await expectLater(repository.import('a.zip', Stream.value([1])), fails(ImportError.unsupported));
  });
}
