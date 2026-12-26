import 'dart:convert';
import 'dart:typed_data';

import 'package:html/parser.dart' as html;
import 'package:xml/xml.dart';

import '../../core/text/blocks.dart';
import 'html_book.dart';
import 'txt_parser.dart';

/// A single web page. Pictures are separate files, so they are left out.
ParsedBook parseHtml(Uint8List bytes, {ImportLimits limits = const ImportLimits(), String fallbackTitle = ''}) {
  if (bytes.length > 30 * 1024 * 1024) throw const ImportException(ImportError.tooLarge);
  final start = latin1.decode(Uint8List.sublistView(bytes, 0, bytes.length < 2048 ? bytes.length : 2048));
  if (start.contains('\u0000') && !_hasBom(bytes)) throw const ImportException(ImportError.unsupported);
  final charset = RegExp(r'''charset\s*=\s*["']?([\w-]+)''', caseSensitive: false).firstMatch(start)?[1];
  final doc = html.parse(decodeNamed(bytes, charset));
  final chapters = assemble([ChapterBuilder('book.html', const MapSource({}), {})..build(doc)], longest: 60000, byHeading: true);
  if (chapters.every((c) => c.text.trim().isEmpty)) throw const ImportException(ImportError.empty);
  String meta(String name) =>
      doc.querySelectorAll('meta').where((m) => m.attributes['name']?.toLowerCase() == name).firstOrNull?.attributes['content']?.trim() ??
      '';
  final title = doc.querySelector('title')?.text.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
  return ParsedBook(
    title: title.isEmpty ? fallbackTitle : title,
    author: meta('author'),
    language: (doc.documentElement?.attributes['lang'] ?? '').toLowerCase().split(RegExp('[-_]')).first,
    subjects: [
      for (final s in meta('keywords').split(',').take(30))
        if (s.trim().isNotEmpty) s.trim(),
    ],
    format: 'html',
    chapters: chapters,
  );
}

bool _hasBom(Uint8List b) => b.length > 1 && ((b[0] == 0xFF && b[1] == 0xFE) || (b[0] == 0xFE && b[1] == 0xFF));

/// Decodes text in a named encoding; unknown names fall back to guessing.
String decodeNamed(Uint8List b, String? name) => switch (name?.toLowerCase()) {
  'windows-1251' || 'cp1251' when !_hasBom(b) => String.fromCharCodes([for (final c in b) c < 0x80 ? c : _cp1251(c)]),
  _ => decodeText(b),
};

int _cp1251(int c) => c >= 0xC0
    ? 0x410 + c - 0xC0
    : const [
        0x402, 0x403, 0x201A, 0x453, 0x201E, 0x2026, 0x2020, 0x2021, 0x20AC, 0x2030, 0x409, 0x2039, 0x40A, 0x40C, 0x40B, 0x40F, //
        0x452, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, 0x98, 0x2122, 0x459, 0x203A, 0x45A, 0x45C, 0x45B, 0x45F,
        0xA0, 0x40E, 0x45E, 0x408, 0xA4, 0x490, 0xA6, 0xA7, 0x401, 0xA9, 0x404, 0xAB, 0xAC, 0xAD, 0xAE, 0x407,
        0xB0, 0xB1, 0x406, 0x456, 0x491, 0xB5, 0xB6, 0xB7, 0x451, 0x2116, 0x454, 0xBB, 0x458, 0x405, 0x455, 0x457,
      ][c - 0x80];

/// FictionBook 2, plain or zipped.
ParsedBook parseFb2(Uint8List bytes, {ImportLimits limits = const ImportLimits(), String fallbackTitle = ''}) {
  if (bytes.length > limits.fileBytes) throw const ImportException(ImportError.tooLarge);
  try {
    var data = bytes;
    if (bytes.length > 3 && bytes[0] == 0x50 && bytes[1] == 0x4B) {
      final zip = ZipSource(bytes, limits);
      final name = zip.names.where((n) => n.toLowerCase().endsWith('.fb2')).firstOrNull;
      if (name == null) throw const ImportException(ImportError.unsupported);
      data = zip.data(name)!;
    }
    final start = latin1.decode(Uint8List.sublistView(data, 0, data.length < 200 ? data.length : 200));
    final encoding = RegExp(r'''encoding\s*=\s*["']([\w-]+)''').firstMatch(start)?[1];
    return _Fb2(XmlDocument.parse(decodeNamed(data, encoding)), fallbackTitle).read();
  } on ImportException {
    rethrow;
  } catch (_) {
    throw const ImportException(ImportError.malformed);
  }
}

class _Fb2 {
  _Fb2(this.doc, this.fallbackTitle);
  final XmlDocument doc;
  final String fallbackTitle;
  final _pictures = <String, Uint8List>{};
  final _pictureNames = <String, String>{};

  /// Which page holds an id, so that links to notes work.
  final _pageOf = <String, int>{};

  static Iterable<XmlElement> _children(XmlElement? e, String name) =>
      e?.childElements.where((c) => c.name.local == name) ?? const <XmlElement>[];
  static XmlElement? _child(XmlElement? e, String name) => _children(e, name).firstOrNull;
  static String _text(XmlElement? e) => e?.innerText.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
  static String? _href(XmlElement e) => e.attributes.where((a) => a.name.local == 'href').firstOrNull?.value;

  ParsedBook read() {
    final root = doc.rootElement;
    if (root.name.local != 'FictionBook') throw const ImportException(ImportError.unsupported);
    for (final b in _children(root, 'binary')) {
      final ext = switch (b.getAttribute('content-type')) {
        'image/jpeg' || 'image/jpg' => 'jpg',
        'image/png' => 'png',
        'image/gif' => 'gif',
        'image/webp' => 'webp',
        _ => null,
      };
      final id = b.getAttribute('id');
      if (ext == null || id == null) continue;
      try {
        final name = 'p${_pictures.length}.$ext';
        _pictures[name] = base64.decode(b.innerText.replaceAll(RegExp(r'\s'), ''));
        _pictureNames[id] = name;
      } on FormatException {
        continue; // one bad picture is no reason to refuse the book
      }
    }

    // Sections of the main text become chapters; so does each other body, such
    // as the notes.
    final pages = <List<XmlElement>>[];
    for (final (i, body) in _children(root, 'body').indexed) {
      final sections = _children(body, 'section').toList();
      if (i > 0 || sections.length < 2) {
        pages.add([body]);
        continue;
      }
      final opening = body.childElements.where((e) => e.name.local != 'section').toList();
      if (opening.isNotEmpty) pages.add(opening);
      pages.addAll([
        for (final s in sections) [s],
      ]);
    }
    for (final (i, page) in pages.indexed) {
      for (final e in page.expand((e) => [e, ...e.descendantElements])) {
        final id = e.getAttribute('id');
        if (id != null) _pageOf.putIfAbsent(id, () => i);
      }
    }
    final images = <String, List<int>>{};
    final builders = [
      for (final (i, page) in pages.indexed)
        ChapterBuilder('c$i.html', MapSource(_pictures), images)..build(html.parse([for (final e in page) _html(e, 0)].join())),
    ];
    final chapters = assemble(builders, longest: 60000);
    if (chapters.every((c) => c.text.trim().isEmpty)) throw const ImportException(ImportError.empty);

    final info = _child(_child(root, 'description'), 'title-info');
    final title = _text(_child(info, 'book-title'));
    final cover = _child(_child(info, 'coverpage'), 'image');
    return ParsedBook(
      title: title.isEmpty ? fallbackTitle : title,
      author: [
        for (final a in _children(info, 'author'))
          [
            for (final n in ['first-name', 'middle-name', 'last-name']) _text(_child(a, n)),
          ].where((s) => s.isNotEmpty).join(' '),
      ].where((s) => s.isNotEmpty).join(', '),
      language: _text(_child(info, 'lang')).toLowerCase().split(RegExp('[-_]')).first,
      subjects: [for (final g in _children(info, 'genre').take(30)) _genre(_text(g))],
      format: 'fb2',
      chapters: chapters,
      images: images,
      cover: cover == null ? null : _pictures[_pictureNames[_href(cover)?.replaceFirst('#', '')]],
    );
  }

  /// The format uses short codes such as `sf_space`.
  static String _genre(String code) {
    final start = code.split('_').first;
    return const {
          'sf': 'Science fiction', 'det': 'Detective', 'thriller': 'Thriller', 'love': 'Romance', 'child': 'Children', //
          'poetry': 'Poetry', 'prose': 'Fiction', 'sci': 'Science', 'comp': 'Technology', 'religion': 'Religion', 'home': 'Health',
        }[code == 'sf_fantasy' ? '' : start] ??
        code.replaceFirst('sf_', '').replaceAll('_', ' ');
  }

  String _html(XmlNode n, int depth) {
    if (n is XmlText || n is XmlCDATA) return const HtmlEscape().convert(n.value ?? '');
    if (n is! XmlElement) return '';
    String inside([int more = 0]) => [for (final c in n.children) _html(c, depth + more)].join();
    final id = n.getAttribute('id');
    final anchor = id == null ? '' : ' id="${const HtmlEscape(HtmlEscapeMode.attribute).convert(id)}"';
    switch (n.name.local) {
      case 'section' || 'body':
        return '<div$anchor>${inside(1)}</div>';
      case 'title':
        final level = depth.clamp(1, 6);
        // Several lines of one title stay one heading.
        return '<h$level$anchor>${[
          for (final p in _children(n, 'p')) [for (final c in p.children) _html(c, depth)].join(),
        ].join(' ')}</h$level>';
      case 'subtitle':
        return '<h4$anchor>${inside()}</h4>';
      case 'emphasis':
        return '<em>${inside()}</em>';
      case 'strong':
        return '<strong>${inside()}</strong>';
      case 'epigraph' || 'cite' || 'annotation':
        return '<blockquote$anchor>${inside()}</blockquote>';
      case 'poem' || 'stanza':
        return '<div$anchor>${inside()}</div>';
      case 'p' || 'v' || 'text-author' || 'date':
        return '<p$anchor>${inside()}</p>';
      case 'table' || 'tr' || 'td' || 'th' || 'sub' || 'sup':
        return '<${n.name.local}>${inside()}</${n.name.local}>';
      case 'a':
        final to = _href(n);
        final page = to == null || !to.startsWith('#') ? null : _pageOf[to.substring(1)];
        return page == null
            ? inside()
            : '<a href="${const HtmlEscape(HtmlEscapeMode.attribute).convert('c$page.html$to')}">${inside()}</a>';
      case 'image':
        final name = _pictureNames[_href(n)?.replaceFirst('#', '')];
        return name == null
            ? ''
            : '<img src="$name" alt="${const HtmlEscape(HtmlEscapeMode.attribute).convert(n.getAttribute('alt') ?? '')}">';
      default:
        return inside();
    }
  }
}
