import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;
import 'package:path/path.dart' as p;

import '../../core/text/blocks.dart';

class ImportLimits {
  const ImportLimits({this.fileBytes = 150 * 1024 * 1024, this.unpackedBytes = 400 * 1024 * 1024, this.entries = 10000});
  final int fileBytes;
  final int unpackedBytes;
  final int entries;
}

/// The files inside a book, by path.
abstract interface class BookSource {
  bool has(String path);
  Uint8List? data(String path);
}

/// Files that were already taken out of a book.
class MapSource implements BookSource {
  const MapSource(this.files);
  final Map<String, Uint8List> files;
  @override
  bool has(String path) => files.containsKey(path);
  @override
  Uint8List? data(String path) => files[path];
}

class ZipSource implements BookSource {
  ZipSource(Uint8List bytes, this.limits) {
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
      if (f.isFile) _files[name] = f;
    }
  }

  final ImportLimits limits;
  final _files = <String, ArchiveFile>{};
  var _unpacked = 0;

  Iterable<String> get names => _files.keys;

  @override
  bool has(String path) => _files.containsKey(path);

  /// Inflates in small steps so a file that lies about its size cannot exhaust
  /// memory before the limit is noticed.
  @override
  Uint8List? data(String path) {
    final f = _files[path];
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
}

class _CallbackSink implements Sink<List<int>> {
  _CallbackSink(this.onData);
  final void Function(List<int>) onData;
  @override
  void add(List<int> d) => onData(d);
  @override
  void close() {}
}

/// Resolves a relative reference inside the archive, or null if it is remote.
String? resolvePath(String dir, String href) {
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
  'p',
  'div',
  'section',
  'article',
  'aside',
  'header',
  'footer',
  'main',
  'nav',
  'figure',
  'figcaption',
  'ul',
  'ol',
  'li',
  'dl',
  'dt',
  'dd',
  'table',
  'tr',
  'blockquote',
  'pre',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'hr',
  'body',
  'html',
  'address',
};

class ChapterBuilder {
  ChapterBuilder(this.path, this.source, this.images);
  final String path;
  final BookSource source;
  final Map<String, List<int>> images;
  final buffer = StringBuffer();
  final blocks = <TextBlock>[];
  final anchors = <String, int>{};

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
    }
    _pending.clear();
    _spans = [];
  }

  void _image(String? src, String alt) {
    final file = src == null ? null : resolvePath(p.posix.dirname(path), src);
    if (file == null || !source.has(file)) return;
    final ext = p.posix.extension(file).toLowerCase();
    if (!const {'.jpg', '.jpeg', '.png', '.gif', '.webp'}.contains(ext)) return;
    _flush();
    var name = images.keys.where((k) => k.endsWith('_${file.hashCode.toUnsigned(32)}$ext')).firstOrNull;
    if (name == null) {
      name = '${images.length}_${file.hashCode.toUnsigned(32)}$ext';
      images[name] = source.data(file)!;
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
      _prefix = parent?.localName == 'ol' ? '${parent!.children.where((c) => c.localName == 'li').toList().indexOf(node) + 1}. ' : '• ';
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

/// Parses a page of a book. Books are often written as XML, where `<br></br>` is
/// one line break and `<title/>` is complete. HTML rules would read two breaks,
/// and take the rest of the page for the title.
dom.Document parsePage(String source) => html.parse(
  source
      .replaceAll(RegExp(r'</br\s*>', caseSensitive: false), '')
      .replaceAllMapped(
        RegExp(r'<(title|script|style|textarea|iframe)\b([^<>]*)/>', caseSensitive: false),
        (m) => '<${m[1]}${m[2]}></${m[1]}>',
      ),
);

/// A piece of a parsed document that becomes one chapter.
class _Section {
  _Section(this.source, this.first, this.last);
  final ChapterBuilder source;

  /// Blocks from [first] up to but not including [last].
  final int first;
  final int last;
  List<TextBlock> get blocks => source.blocks.sublist(first, last);
  int get start => source.blocks[first].start;
  int get end => source.blocks[last - 1].end;

  String? get heading {
    final h = blocks.where((b) => b.type == BlockType.heading).firstOrNull;
    return h == null ? null : source.buffer.toString().substring(h.start, h.end).replaceAll('\n', ' ');
  }
}

/// Turns parsed documents into chapters and connects the links between them.
///
/// Formats without real chapters pass [longest], so that a whole book in one
/// document is divided at a paragraph, and [byHeading] to divide at headings.
List<ParsedChapter> assemble(List<ChapterBuilder> builders, {Map<String, String> titles = const {}, int? longest, bool byHeading = false}) {
  final sections = <_Section>[];
  for (final b in builders) {
    if (b.blocks.isEmpty) continue;
    var first = 0;
    var text = false; // more than headings so far
    for (var i = 0; i < b.blocks.length; i++) {
      final block = b.blocks[i];
      final heading = block.type == BlockType.heading;
      final tooLong = longest != null && block.end > block.start && block.end - b.blocks[first].start > longest;
      if (i > first && text && ((byHeading && heading && block.level <= 2) || tooLong)) {
        sections.add(_Section(b, first, i));
        first = i;
        text = false;
      }
      if (!heading) text = true;
    }
    sections.add(_Section(b, first, b.blocks.length));
  }

  // Resolve internal links once every document's anchors are known.
  String? resolveLink(String from, String href) {
    if (RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*:').hasMatch(href)) return null; // external
    final hash = href.indexOf('#');
    final file = hash == 0 ? from : resolvePath(p.posix.dirname(from), hash < 0 ? href : href.substring(0, hash));
    final first = sections.indexWhere((s) => s.source.path == file);
    if (first < 0) return null;
    final at = hash < 0 ? 0 : sections[first].source.anchors[href.substring(hash + 1)] ?? 0;
    var i = first;
    while (i + 1 < sections.length && sections[i + 1].source.path == file && sections[i + 1].start <= at) {
      i++;
    }
    return '$i:${at < sections[i].start ? 0 : at - sections[i].start}';
  }

  return [
    for (final s in sections)
      ParsedChapter(
        title: (s.first == 0 ? titles[s.source.path] : null) ?? s.heading,
        text: s.source.buffer.toString().substring(s.start, s.end),
        blocks: [
          for (final block in s.blocks)
            TextBlock(
              block.type,
              block.start - s.start,
              block.end - s.start,
              level: block.level,
              image: block.image,
              alt: block.alt,
              spans: [
                for (final x in block.spans)
                  if (x.link == null ? null : resolveLink(s.source.path, x.link!) case final link)
                    if (x.bold || x.italic || link != null)
                      InlineSpan(x.start - s.start, x.end - s.start, bold: x.bold, italic: x.italic, link: link),
              ],
            ),
        ],
      ),
  ];
}
