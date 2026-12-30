import 'dart:convert';
import 'dart:typed_data';

import 'package:html/dom.dart' as dom;
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../core/text/blocks.dart';
import 'html_book.dart';

ParsedBook parseEpub(Uint8List bytes, {ImportLimits limits = const ImportLimits(), String fallbackTitle = ''}) {
  if (bytes.length > limits.fileBytes) throw const ImportException(ImportError.tooLarge);
  try {
    return _EpubReader(bytes, limits, fallbackTitle).read();
  } on ImportException {
    rethrow;
  } catch (_) {
    // Parser errors can quote book content, so the cause is deliberately dropped.
    throw const ImportException(ImportError.malformed);
  }
}

/// Fonts scrambled with these algorithms are not DRM.
const _fontObfuscation = {'http://www.idpf.org/2008/embedding', 'http://ns.adobe.com/pdf/enc#RC'};

class _EpubReader {
  _EpubReader(Uint8List bytes, ImportLimits limits, this.fallbackTitle) : files = ZipSource(bytes, limits);

  final String fallbackTitle;
  final ZipSource files;

  String? text(String path) {
    final d = files.data(path);
    if (d == null) return null;
    if (d.length > 2 && ((d[0] == 0xFF && d[1] == 0xFE) || (d[0] == 0xFE && d[1] == 0xFF))) {
      final big = d[0] == 0xFE;
      return String.fromCharCodes([for (var i = 2; i + 1 < d.length; i += 2) big ? d[i] << 8 | d[i + 1] : d[i + 1] << 8 | d[i]]);
    }
    final s = utf8.decode(d, allowMalformed: true);
    return s.startsWith('\uFEFF') ? s.substring(1) : s;
  }

  ParsedBook read() {
    _rejectDrm();
    final container = text('META-INF/container.xml');
    if (container == null) throw const ImportException(ImportError.malformed);
    final opfPath = _named(XmlDocument.parse(container), 'rootfile').first.getAttribute('full-path')!;
    final opf = XmlDocument.parse(text(opfPath)!);
    final base = p.posix.dirname(opfPath);

    String meta(String name) => _named(opf, name).map((e) => e.innerText.trim()).firstWhere((s) => s.isNotEmpty, orElse: () => '');

    final manifest = <String, XmlElement>{};
    for (final item in _named(opf, 'item')) {
      final id = item.getAttribute('id');
      if (id != null) manifest[id] = item;
    }
    final spine = <String>[];
    for (final ref in _named(opf, 'itemref')) {
      final item = manifest[ref.getAttribute('idref')];
      final href = item?.getAttribute('href');
      if (href == null) continue;
      final path = resolvePath(base, href);
      if (path != null && files.has(path) && !spine.contains(path)) spine.add(path);
    }
    if (spine.isEmpty) throw const ImportException(ImportError.malformed);

    final toc = _toc(opf, manifest, base);
    final images = <String, List<int>>{};
    final builders = <ChapterBuilder>[];
    for (final path in spine) {
      final source = text(path);
      if (source == null) continue;
      final b = ChapterBuilder(path, files, images)..build(parsePage(source));
      builders.add(b);
    }
    final chapters = assemble(builders, toc: toc);
    if (chapters.every((c) => c.text.trim().isEmpty)) throw const ImportException(ImportError.empty);
    final title = meta('title');
    return ParsedBook(
      title: title.isEmpty ? fallbackTitle : title,
      author: _named(opf, 'creator').map((e) => e.innerText.trim()).where((s) => s.isNotEmpty).join(', '),
      language: meta('language').toLowerCase().split(RegExp('[-_]')).first,
      subjects: [
        for (final e in _named(opf, 'subject').take(30))
          if (e.innerText.trim() case final s when s.isNotEmpty) s,
      ],
      format: 'epub',
      chapters: chapters,
      images: images,
      cover: _cover(opf, manifest, base),
    );
  }

  void _rejectDrm() {
    if (files.names.any((n) => n == 'META-INF/rights.xml' || n == 'META-INF/sinf.xml' || n == 'META-INF/license.lcpl')) {
      throw const ImportException(ImportError.drm);
    }
    final enc = text('META-INF/encryption.xml');
    if (enc == null) return;
    for (final data in _named(XmlDocument.parse(enc), 'EncryptedData')) {
      final method = data.childElements.where((e) => e.name.local == 'EncryptionMethod').firstOrNull;
      if (!_fontObfuscation.contains(method?.getAttribute('Algorithm'))) throw const ImportException(ImportError.drm);
    }
  }

  Map<String, List<TocEntry>> _toc(XmlDocument opf, Map<String, XmlElement> manifest, String base) {
    // EPUB 3 books often also hold the older format; one of them is enough.
    final nav = <String, List<TocEntry>>{}, ncx = <String, List<TocEntry>>{};
    void add(Map<String, List<TocEntry>> to, String dir, String? href, String title, int depth) {
      if (href == null) return;
      final [file, ...rest] = href.split('#');
      final path = resolvePath(dir, file);
      final t = title.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (path != null && t.isNotEmpty) (to[path] ??= []).add((anchor: rest.join('#'), title: t, depth: depth));
    }

    // A broken table of contents should not make a readable book unreadable.
    try {
      for (final item in manifest.values) {
        final path = resolvePath(base, item.getAttribute('href') ?? '');
        if (path == null) continue;
        final dir = p.posix.dirname(path);
        if ((item.getAttribute('properties') ?? '').split(' ').contains('nav')) {
          final navs = parsePage(text(path) ?? '').querySelectorAll('nav');
          final list = navs.where((n) => (n.attributes['epub:type'] ?? '').split(' ').contains('toc')).firstOrNull ?? navs.firstOrNull;
          for (final a in list?.querySelectorAll('a') ?? const <dom.Element>[]) {
            var depth = 0;
            for (dom.Element? e = a.parent; e != null && !identical(e, list); e = e.parent) {
              if (e.localName == 'ol') depth++;
            }
            add(nav, dir, a.attributes['href'], a.text, depth);
          }
        } else if (item.getAttribute('media-type') == 'application/x-dtbncx+xml') {
          for (final point in _named(XmlDocument.parse(text(path) ?? '<x/>'), 'navPoint')) {
            final label = point.childElements.where((e) => e.name.local == 'navLabel').firstOrNull;
            final content = point.childElements.where((e) => e.name.local == 'content').firstOrNull;
            final depth = point.ancestorElements.where((e) => e.name.local == 'navPoint').length + 1;
            add(ncx, dir, content?.getAttribute('src'), label?.innerText ?? '', depth);
          }
        }
      }
    } on ImportException {
      rethrow;
    } catch (_) {}
    return nav.isEmpty ? ncx : nav;
  }

  List<int>? _cover(XmlDocument opf, Map<String, XmlElement> manifest, String base) {
    var item = manifest.values.where((i) => (i.getAttribute('properties') ?? '').contains('cover-image')).firstOrNull;
    item ??= manifest[_named(opf, 'meta').where((m) => m.getAttribute('name') == 'cover').firstOrNull?.getAttribute('content')];
    final href = item?.getAttribute('href');
    if (href == null || !(item!.getAttribute('media-type') ?? '').startsWith('image/')) return null;
    final path = resolvePath(base, href);
    return path == null || path.endsWith('.svg') ? null : files.data(path);
  }
}

Iterable<XmlElement> _named(XmlNode n, String local) => n.descendants.whereType<XmlElement>().where((e) => e.name.local == local);
