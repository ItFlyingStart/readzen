import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/text/blocks.dart';
import 'package:readzen/features/library/epub_parser.dart';
import 'package:readzen/features/library/html_book.dart';
import 'package:readzen/features/library/txt_parser.dart';

import '../epub_fixture.dart';

Matcher fails(ImportError e) => throwsA(isA<ImportException>().having((x) => x.error, 'error', e));

void main() {
  test('reads metadata, structure and inline styles with exact offsets', () {
    final b = parseEpub(
      buildEpub([
        '<h1>One</h1><p>Plain <b>bold</b> and\n   <em>soft</em> text.</p><ul><li>first</li><li>second</li></ul>',
        '<p id="x">Second <a href="c0.xhtml">back</a></p>',
      ]),
    );
    expect((b.title, b.author, b.language, b.chapters.length), ('The Quiet Path', 'A. Writer', 'en', 2));
    final c = b.chapters.first;
    expect(c.title, 'Part 1');
    expect(c.text, 'One\nPlain bold and soft text.\n• first\n• second');
    final p = c.blocks[1];
    expect([for (final s in p.spans) c.text.substring(s.start, s.end)], ['bold', 'soft']);
    for (final x in c.blocks) {
      expect(c.text.substring(x.start, x.end).contains('\n'), isFalse);
    }
    expect(b.chapters[1].blocks.single.spans.single.link, '0:0');
  });

  test('reads line breaks and empty tags written as XML', () {
    final c = parseEpub(buildEpub(['<title/><script src="x.js"/><h1>One<br></br>Two</h1><p>Text.</p>'])).chapters.single;
    expect(c.text, 'One\nTwo\nText.');
  });

  test('blocks survive a JSON round trip', () {
    final c = parseEpub(buildEpub(['<h2>T</h2><p>a <b>b</b></p><hr/>'])).chapters.single;
    expect(encodeBlocks(decodeBlocks(encodeBlocks(c.blocks))), encodeBlocks(c.blocks));
  });

  test('drops scripts, styles and remote references', () {
    final c = parseEpub(
      buildEpub(['<script>evil()</script><style>p{}</style><p>Safe <a href="https://example.com">link</a><img src="https://example.com/a.png"/></p>']),
    ).chapters.single;
    expect(c.text, 'Safe link');
    expect(c.blocks.single.spans, isEmpty);
  });

  test('keeps right-to-left and accented text intact', () {
    final c = parseEpub(buildEpub(['<p>שלום עולם</p><p>één café 😀 reünie</p>'])).chapters.single;
    expect(c.text, 'שלום עולם\néén café 😀 reünie');
  });

  test('rejects DRM but accepts obfuscated fonts', () {
    String enc(String algorithm) =>
        '<encryption><EncryptedData><EncryptionMethod Algorithm="$algorithm"/></EncryptedData></encryption>';
    expect(
      () => parseEpub(buildEpub(['<p>x</p>'], extra: {'META-INF/encryption.xml': enc('http://www.w3.org/2001/04/xmlenc#aes256-cbc')})),
      fails(ImportError.drm),
    );
    expect(() => parseEpub(buildEpub(['<p>x</p>'], extra: {'META-INF/rights.xml': '<x/>'})), fails(ImportError.drm));
    expect(
      parseEpub(buildEpub(['<p>x</p>'], extra: {'META-INF/encryption.xml': enc('http://www.idpf.org/2008/embedding')})).chapters,
      hasLength(1),
    );
  });

  test('rejects damaged, unsafe, oversized and empty files', () {
    expect(() => parseEpub(Uint8List.fromList(utf8.encode('not a zip'))), fails(ImportError.malformed));
    final good = buildEpub(['<p>hello</p>']);
    expect(() => parseEpub(Uint8List.sublistView(good, 0, good.length ~/ 2)), fails(ImportError.malformed));
    expect(() => parseEpub(buildEpub(['<p>x</p>'], extra: {'../evil.txt': 'x'})), fails(ImportError.unsafe));
    expect(() => parseEpub(buildEpub(['<p></p>'])), throwsA(isA<ImportException>()));
    final bomb = buildEpub(['<p>${'a' * 3000000}</p>']);
    expect(bomb.length, lessThan(100000));
    expect(() => parseEpub(bomb, limits: const ImportLimits(unpackedBytes: 1000000)), fails(ImportError.tooLarge));
  });

  test('decodes text encodings', () {
    expect(decodeText(Uint8List.fromList([0x93, 0x48, 0xE9, 0x94, 0x80])), '“Hé”€');
    expect(decodeText(Uint8List.fromList(utf8.encode('\uFEFFcafé'))), 'café');
    expect(decodeText(Uint8List.fromList([0xFF, 0xFE, 0x41, 0x00])), 'A');
  });

  test('splits plain text into chapters and joins wrapped lines', () {
    final b = parseTxt(
      Uint8List.fromList(utf8.encode('Chapter 1\n\nA line\nthat wraps.\n\nNext.\n\nHoofdstuk 2\n\nTwee.')),
      fallbackTitle: 'File',
    );
    expect([for (final c in b.chapters) c.title], ['Chapter 1', 'Hoofdstuk 2']);
    expect(b.chapters.first.text, 'Chapter 1\nA line that wraps.\nNext.');
    expect(() => parseTxt(Uint8List.fromList([65, 0, 1, 2]), fallbackTitle: ''), fails(ImportError.unsupported));
    expect(() => parseTxt(Uint8List(0), fallbackTitle: ''), fails(ImportError.empty));
  });
}
