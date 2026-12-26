import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../../core/text/blocks.dart';

class ImportLimits {
  const ImportLimits({
    this.fileBytes = 150 * 1024 * 1024,
    this.unpackedBytes = 400 * 1024 * 1024,
    this.entries = 10000,
  });
  final int fileBytes;
  final int unpackedBytes;
  final int entries;
}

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
  _EpubReader(Uint8List bytes, this.limits, this.fallbackTitle) {
    final archive = ZipDecoder().decodeBytes(bytes);
    if (archive.length > limits.entries) throw const ImportException(ImportError.tooLarge);
    for (final f in archive) {
      final name = f.name;
      if (name.contains('\\') ||
          name.startsWith('/') ||
          name.contains('\u0000') ||
          RegExp(r'^[A-Za-z]:').hasMatch(name) ||
          name.split('/').contains('..')) {
        throw const ImportException(ImportError.unsafe);
      }
      if (f.isFile) files[name] = f;
    }
  }

  final ImportLimits limits;
  final String fallbackTitle;
  final files = <String, ArchiveFile>{};
  var _unpacked = 0;

  /// Inflates in small steps so a file that lies about its size cannot exhaust
  /// memory before the limit is noticed.
  Uint8List? data(String path) {
    final f = files[path];
    if (f == null) return null;
    final raw = f.rawContent?.getStream(decompress: false).toUint8List();
    if (raw == null || f.compression != CompressionType.deflate) {
      if (f.compression == CompressionType.bzip2) throw const ImportException(ImportError.malformed);
      final c = raw ?? f.content;
      _count(c.length);
      return c;
    }
    final out = BytesBuilder(copy: false);
    final sink = io.ZLibDecoder(raw: true).startChunkedConversion(
      ByteConversionSink.from(
        _CallbackSink((chunk) {
          _count(chunk.length);
          out.add(chunk);
        }),
      ),
    );
    for (var i = 0; i < raw.length; i += 4096) {
      sink.add(Uint8List.sublistView(raw, i, i + 4096 > raw.length ? raw.length : i + 4096));
    }
    sink.close();
    return out.takeBytes();
  }

  void _count(int n) {
    _unpacked += n;
    if (_unpacked > limits.unpackedBytes) throw const ImportException(ImportError.tooLarge);
  }

  String? text(String path) {
    final d = data(path);
    if (d == null) return null;
    if (d.length > 2 && ((d[0] == 0xFF && d[1] == 0xFE) || (d[0] == 0xFE && d[1] == 0xFF))) {
      final big = d[0] == 0xFE;
      return String.fromCharCodes([
        for (var i = 2; i + 1 < d.length; i += 2) big ? d[i] << 8 | d[i + 1] : d[i + 1] << 8 | d[i],
      ]);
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
      final path = _resolve(base, href);
      if (path != null && files.containsKey(path) && !spine.contains(path)) spine.add(path);
    }
    if (spine.isEmpty) throw const ImportException(ImportError.malformed);

    final titles = _toc(opf, manifest, base);
    final images = <String, List<int>>{};
    final builders = <_ChapterBuilder>[];
    for (final path in spine) {
      final source = text(path);
      if (source == null) continue;
      final b = _ChapterBuilder(path, this, images)..build(html.parse(source));
      builders.add(b);
    }
    // Resolve internal links once every chapter's anchors are known.
    final kept = builders.where((b) => b.blocks.isNotEmpty).toList();
    final ordinals = {for (var i = 0; i < kept.length; i++) kept[i].path: i};
    String? resolveLink(String from, String href) {
      if (RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*:').hasMatch(href)) return null; // external
      final hash = href.indexOf('#');
      final file = hash == 0 ? from : _resolve(p.posix.dirname(from), hash < 0 ? href : href.substring(0, hash));
      final ordinal = ordinals[file];
      if (ordinal == null) return null;
      final offset = hash < 0 ? 0 : kept[ordinal].anchors[href.substring(hash + 1)] ?? 0;
      return '$ordinal:$offset';
    }

    final chapters = [
      for (final b in kept)
        ParsedChapter(
          title: titles[b.path] ?? b.firstHeading,
          text: b.buffer.toString(),
          blocks: [
            for (final block in b.blocks)
              TextBlock(
                block.type,
                block.start,
                block.end,
                level: block.level,
                image: block.image,
                alt: block.alt,
                spans: [
                  for (final s in block.spans)
                    if (s.bold || s.italic || (s.link != null && resolveLink(b.path, s.link!) != null))
                      InlineSpan(
                        s.start,
                        s.end,
                        bold: s.bold,
                        italic: s.italic,
                        link: s.link == null ? null : resolveLink(b.path, s.link!),
                      ),
                ],
              ),
          ],
        ),
    ];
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
    if (files.keys.any((n) => n == 'META-INF/rights.xml' || n == 'META-INF/sinf.xml' || n == 'META-INF/license.lcpl')) {
      throw const ImportException(ImportError.drm);
    }
    final enc = text('META-INF/encryption.xml');
    if (enc == null) return;
    for (final data in _named(XmlDocument.parse(enc), 'EncryptedData')) {
      final method = data.childElements.where((e) => e.name.local == 'EncryptionMethod').firstOrNull;
      if (!_fontObfuscation.contains(method?.getAttribute('Algorithm'))) throw const ImportException(ImportError.drm);
    }
  }

  Map<String, String> _toc(XmlDocument opf, Map<String, XmlElement> manifest, String base) {
    final out = <String, String>{};
    void add(String dir, String? href, String title) {
      if (href == null) return;
      final path = _resolve(dir, href.split('#').first);
      final t = title.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (path != null && t.isNotEmpty) out.putIfAbsent(path, () => t);
    }

    // A broken table of contents should not make a readable book unreadable.
    try {
      for (final item in manifest.values) {
        final path = _resolve(base, item.getAttribute('href') ?? '');
        if (path == null) continue;
        final dir = p.posix.dirname(path);
        if ((item.getAttribute('properties') ?? '').split(' ').contains('nav')) {
          final doc = html.parse(text(path) ?? '');
          final navs = doc.querySelectorAll('nav');
          final nav = navs.where((n) => n.attributes['epub:type'] == 'toc').firstOrNull ?? navs.firstOrNull;
          for (final a in nav?.querySelectorAll('a') ?? const <dom.Element>[]) {
            add(dir, a.attributes['href'], a.text);
          }
        } else if (item.getAttribute('media-type') == 'application/x-dtbncx+xml') {
          final ncx = XmlDocument.parse(text(path) ?? '<x/>');
          for (final point in _named(ncx, 'navPoint')) {
            final label = point.childElements.where((e) => e.name.local == 'navLabel').firstOrNull;
            final content = point.childElements.where((e) => e.name.local == 'content').firstOrNull;
            add(dir, content?.getAttribute('src'), label?.innerText ?? '');
          }
        }
      }
    } on ImportException {
      rethrow;
    } catch (_) {}
    return out;
  }

  List<int>? _cover(XmlDocument opf, Map<String, XmlElement> manifest, String base) {
    var item = manifest.values.where((i) => (i.getAttribute('properties') ?? '').contains('cover-image')).firstOrNull;
    item ??= manifest[_named(opf, 'meta').where((m) => m.getAttribute('name') == 'cover').firstOrNull?.getAttribute('content')];
    final href = item?.getAttribute('href');
    if (href == null || !(item!.getAttribute('media-type') ?? '').startsWith('image/')) return null;
    final path = _resolve(base, href);
    return path == null || path.endsWith('.svg') ? null : data(path);
  }
}

Iterable<XmlElement> _named(XmlNode n, String local) => n.descendants.whereType<XmlElement>().where((e) => e.name.local == local);

/// Resolves a relative reference inside the archive, or null if it is remote.
String? _resolve(String dir, String href) {
  if (href.isEmpty || RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*:').hasMatch(href) || href.startsWith('//')) return null;
  String decoded;
  try {
    decoded = Uri.decodeComponent(href);
  } catch (_) {
    decoded = href;
  }
  final path = p.posix.normalize(p.posix.join(dir == '.' ? '' : dir, decoded));
  return path.startsWith('..') ? null : path;
}

const _skipped = {'script', 'style', 'head', 'iframe', 'object', 'embed', 'audio', 'video', 'form', 'template', 'noscript', 'math'};
const _blockTags = {
  'p', 'div', 'section', 'article', 'aside', 'header', 'footer', 'main', 'nav', 'figure', 'figcaption', 'ul', 'ol', 'li',
  'dl', 'dt', 'dd', 'table', 'tr', 'blockquote', 'pre', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'hr', 'body', 'html', 'address',
};

class _ChapterBuilder {
  _ChapterBuilder(this.path, this.reader, this.images);
  final String path;
  final _EpubReader reader;
  final Map<String, List<int>> images;
  final buffer = StringBuffer();
  final blocks = <TextBlock>[];
  final anchors = <String, int>{};
  String? firstHeading;

  final _pending = StringBuffer();
  var _spans = <InlineSpan>[];
  var _type = BlockType.paragraph;
  var _level = 0;
  var _prefix = '';

  int get _base => buffer.isEmpty ? 0 : buffer.length + 1;

  void build(dom.Document doc) {
    final body = doc.body;
    if (body != null) _walk(body, false, false, null);
    _flush();
  }

  void _flush() {
    final raw = _pending.toString();
    final text = raw.trimRight();
    if (text.trim().isNotEmpty) {
      final base = _base;
      if (buffer.isNotEmpty) buffer.write('\n');
      buffer.write(text);
      final end = base + text.length;
      blocks.add(
        TextBlock(
          _type,
          base,
          end,
          level: _level,
          spans: [
            for (final s in _spans)
              if (s.start < end) InlineSpan(s.start, s.end > end ? end : s.end, bold: s.bold, italic: s.italic, link: s.link),
          ],
        ),
      );
      if (_type == BlockType.heading) firstHeading ??= text.replaceAll('\n', ' ');
    }
    _pending.clear();
    _spans = [];
  }

  void _image(String? src, String alt) {
    final file = src == null ? null : _resolve(p.posix.dirname(path), src);
    if (file == null || !reader.files.containsKey(file)) return;
    final ext = p.posix.extension(file).toLowerCase();
    if (!const {'.jpg', '.jpeg', '.png', '.gif', '.webp'}.contains(ext)) return;
    _flush();
    var name = images.keys.where((k) => k.endsWith('_${file.hashCode.toUnsigned(32)}$ext')).firstOrNull;
    if (name == null) {
      name = '${images.length}_${file.hashCode.toUnsigned(32)}$ext';
      images[name] = reader.data(file)!;
    }
    final at = buffer.length;
    blocks.add(TextBlock(BlockType.image, at, at, image: name, alt: alt.trim()));
  }

  void _append(String s, bool bold, bool italic, String? link) {
    if (_pending.isEmpty && _prefix.isNotEmpty && s.trim().isNotEmpty) {
      _pending.write(_prefix);
      _prefix = '';
    }
    final start = _base + _pending.length;
    _pending.write(s);
    if (bold || italic || link != null) {
      _spans.add(InlineSpan(start, start + s.length, bold: bold, italic: italic, link: link));
    }
  }

  void _walk(dom.Node node, bool bold, bool italic, String? link) {
    if (node is dom.Text) {
      var s = node.text;
      if (_type != BlockType.preformatted) {
        s = s.replaceAll(RegExp(r'[ \t\r\n\f]+'), ' ');
        final sofar = _pending.toString();
        if ((sofar.isEmpty || sofar.endsWith(' ') || sofar.endsWith('\n')) && s.startsWith(' ')) s = s.substring(1);
      } else {
        s = s.replaceAll('\r\n', '\n');
      }
      s = s.replaceAll('\u00AD', ''); // soft hyphens break word matching and speech
      if (s.isNotEmpty) _append(s, bold, italic, link);
      return;
    }
    if (node is! dom.Element) return;
    final tag = node.localName ?? '';
    if (_skipped.contains(tag)) return;
    final isBlock = _blockTags.contains(tag);
    if (isBlock) _flush();
    final id = node.id.isNotEmpty ? node.id : (tag == 'a' ? node.attributes['name'] ?? '' : '');
    if (id.isNotEmpty) anchors[id] = _base + _pending.length;

    if (tag == 'br') return _append('\n', false, false, null);
    if (tag == 'hr') {
      blocks.add(TextBlock(BlockType.separator, buffer.length, buffer.length));
      return;
    }
    if (tag == 'img') return _image(node.attributes['src'], node.attributes['alt'] ?? '');
    if (tag == 'svg') {
      for (final e in node.querySelectorAll('image')) {
        final href = e.attributes.entries.where((a) => a.key.toString().endsWith('href')).firstOrNull;
        _image(href?.value, '');
      }
      return;
    }

    final savedType = _type, savedLevel = _level;
    final heading = RegExp(r'^h([1-6])$').firstMatch(tag);
    if (heading != null) {
      _type = BlockType.heading;
      _level = int.parse(heading.group(1)!);
    } else if (tag == 'blockquote') {
      _type = BlockType.quote;
    } else if (tag == 'pre') {
      _type = BlockType.preformatted;
    } else if (tag == 'li') {
      _type = BlockType.listItem;
      final parent = node.parent;
      _prefix = parent?.localName == 'ol'
          ? '${parent!.children.where((c) => c.localName == 'li').toList().indexOf(node) + 1}. '
          : '• ';
    }
    final href = tag == 'a' ? node.attributes['href'] : null;
    for (final child in node.nodes) {
      _walk(child, bold || tag == 'b' || tag == 'strong', italic || const {'i', 'em', 'cite'}.contains(tag), href ?? link);
    }
    if (tag == 'td' || tag == 'th') _append(' ', false, false, null);
    if (isBlock) _flush();
    if (tag == 'li') _prefix = '';
    _type = savedType;
    _level = savedLevel;
  }
}

class _CallbackSink implements Sink<List<int>> {
  _CallbackSink(this.onData);
  final void Function(List<int>) onData;
  @override
  void add(List<int> d) => onData(d);
  @override
  void close() {}
}
