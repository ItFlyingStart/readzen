import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

const _container =
    '<?xml version="1.0"?><container xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles>'
    '<rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>';

/// Builds a small EPUB from chapter bodies. All text is written for this test.
Uint8List buildEpub(List<String> bodies, {String title = 'The Quiet Path', String language = 'en', List<String> subjects = const [], Map<String, String> extra = const {}}) {
  final a = Archive();
  void add(String name, String content) => a.addFile(
    // A fixed time, so that the same book always has the same hash.
    ArchiveFile.bytes(name, utf8.encode(content))..lastModTime = 1700000000,
  );
  add('mimetype', 'application/epub+zip');
  add('META-INF/container.xml', _container);
  add(
    'OEBPS/content.opf',
    '<?xml version="1.0"?><package xmlns="http://www.idpf.org/2007/opf" xmlns:dc="http://purl.org/dc/elements/1.1/" version="3.0">'
        '<metadata><dc:title>$title</dc:title><dc:creator>A. Writer</dc:creator><dc:language>$language</dc:language>'
        '${[for (final s in subjects) '<dc:subject>$s</dc:subject>'].join()}</metadata><manifest>'
        '<item id="nav" href="nav.xhtml" properties="nav" media-type="application/xhtml+xml"/>'
        '${[for (var i = 0; i < bodies.length; i++) '<item id="c$i" href="text/c$i.xhtml" media-type="application/xhtml+xml"/>'].join()}'
        '</manifest><spine>${[for (var i = 0; i < bodies.length; i++) '<itemref idref="c$i"/>'].join()}</spine></package>',
  );
  add(
    'OEBPS/nav.xhtml',
    '<html xmlns="http://www.w3.org/1999/xhtml"><body><nav epub:type="toc"><ol>'
        '${[for (var i = 0; i < bodies.length; i++) '<li><a href="text/c$i.xhtml">Part ${i + 1}</a></li>'].join()}</ol></nav></body></html>',
  );
  for (final (i, b) in bodies.indexed) {
    add('OEBPS/text/c$i.xhtml', '<html xmlns="http://www.w3.org/1999/xhtml"><head><title>x</title></head><body>$b</body></html>');
  }
  extra.forEach(add);
  return Uint8List.fromList(ZipEncoder().encode(a));
}
