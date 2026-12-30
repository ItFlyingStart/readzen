import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:html/parser.dart' as html;

import '../../core/text/blocks.dart';
import 'html_book.dart';
import 'txt_parser.dart' show decodeText;

/// Reads Kindle books without DRM: MOBI, PRC, AZW and AZW3 (KF8).
///
/// The layout is documented at https://wiki.mobileread.com/wiki/MOBI. Only what
/// reading needs is used: text, headings, links, pictures and book details.
ParsedBook parseMobi(Uint8List bytes, {ImportLimits limits = const ImportLimits(), String fallbackTitle = ''}) {
  if (bytes.length > limits.fileBytes) throw const ImportException(ImportError.tooLarge);
  try {
    return _MobiReader(bytes, limits, fallbackTitle).read();
  } on ImportException {
    rethrow;
  } catch (_) {
    // As for EPUB: the cause could quote the book, so it is dropped.
    throw const ImportException(ImportError.malformed);
  }
}

extension on Uint8List {
  int u16(int at) => this[at] << 8 | this[at + 1];
  int u32(int at) => u16(at) << 16 | u16(at + 2);
  String ascii(int at, int length) => String.fromCharCodes(this, at, at + length);
}

const _none = 0xFFFFFFFF;

/// Text to insert, or to put in place of [length] bytes at [at].
typedef _Edit = ({int at, int length, String text});

class _MobiReader {
  _MobiReader(this.file, this.limits, this.fallbackTitle);
  final Uint8List file;
  final ImportLimits limits;
  final String fallbackTitle;

  final _starts = <int>[];
  late final Uint8List head;
  late final int _headerLength;
  final _details = <int, List<Uint8List>>{};
  late final bool _utf8;
  late final int _firstPicture;
  final _pictures = <String, Uint8List>{};

  Uint8List record(int i) {
    if (i < 0 || i >= _starts.length) throw const FormatException();
    return Uint8List.sublistView(file, _starts[i], i + 1 < _starts.length ? _starts[i + 1] : file.length);
  }

  ParsedBook read() {
    if (file.length < 80) throw const ImportException(ImportError.malformed);
    final type = file.ascii(60, 8);
    if (type != 'BOOKMOBI' && type != 'TEXtREAd') throw const ImportException(ImportError.unsupported);
    final count = file.u16(76);
    for (var i = 0; i < count; i++) {
      final at = file.u32(78 + i * 8);
      if (at > file.length || (_starts.isNotEmpty && at < _starts.last)) throw const FormatException();
      _starts.add(at);
    }
    head = record(0);
    if (head.u16(12) != 0) throw const ImportException(ImportError.drm);
    final mobi = head.length >= 24 && head.ascii(16, 4) == 'MOBI';
    _headerLength = mobi ? head.u32(20) : 0;
    _utf8 = mobi && head.u32(28) == 65001;
    _firstPicture = mobi ? _field(108) : _none;
    if (mobi && _field(128, 0) & 0x40 != 0) _readDetails(16 + _headerLength);

    final raw = _text();
    // Files made for both old and new readers start with the old book.
    final parts = mobi && _field(36, 0) == 8 ? _modern(raw) : _classic(raw, mobi);

    final images = <String, List<int>>{};
    final source = MapSource(_pictures);
    final builders = [for (final (i, t) in parts.documents.indexed) ChapterBuilder(_name(i), source, images)..build(parsePage(t))];
    final chapters = assemble(
      builders,
      toc: {
        for (final e in parts.titles.entries) e.key: [(anchor: '', title: e.value, depth: 1)],
      },
      longest: 60000,
      byHeading: parts.documents.length < 3,
    );
    if (chapters.every((c) => c.text.trim().isEmpty)) throw const ImportException(ImportError.empty);
    final title = _detail(503).firstOrNull ?? _fullName(mobi);
    return ParsedBook(
      title: title.isEmpty ? fallbackTitle : title,
      author: _detail(100).join(', '),
      language: _language(mobi),
      subjects: [for (final s in _detail(105)) ...s.split(';').map((x) => x.trim()).where((x) => x.isNotEmpty)].take(30).toList(),
      format: mobi && _field(36, 0) == 8 ? 'azw3' : 'mobi',
      chapters: chapters,
      images: images,
      cover: _cover(),
    );
  }

  /// A header number that older files may not have.
  int _field(int at, [int fallback = _none]) => at + 4 <= 16 + _headerLength && at + 4 <= head.length ? head.u32(at) : fallback;

  String _name(int i) => 'c$i.html';

  // --- Details ------------------------------------------------------------

  void _readDetails(int at) {
    if (at + 12 > head.length || head.ascii(at, 4) != 'EXTH') return;
    final n = head.u32(at + 8);
    var p = at + 12;
    for (var i = 0; i < n && p + 8 <= head.length; i++) {
      final length = head.u32(p + 4);
      if (length < 8 || p + length > head.length) return;
      (_details[head.u32(p)] ??= []).add(Uint8List.sublistView(head, p + 8, p + length));
      p += length;
    }
  }

  String _decode(Uint8List b) => _utf8 ? utf8.decode(b, allowMalformed: true) : _windows(b);

  /// [decodeText] would guess; here the file states its encoding.
  String _windows(Uint8List b) => decodeText(b, windows: true);

  List<String> _detail(int id) => [
    for (final d in _details[id] ?? const <Uint8List>[])
      if (html.parseFragment(_decode(d)).text?.trim() case final s? when s.isNotEmpty) s,
  ];

  String _fullName(bool mobi) {
    if (mobi) {
      final at = _field(84, 0), length = _field(88, 0);
      if (length > 0 && at + length <= head.length) {
        return _decode(Uint8List.sublistView(head, at, at + length)).trim();
      }
    }
    return '';
  }

  String _language(bool mobi) {
    final stated = _detail(524).firstOrNull;
    if (stated != null) return stated.toLowerCase().split(RegExp('[-_]')).first;
    // Windows language numbers.
    const names = {7: 'de', 9: 'en', 10: 'es', 12: 'fr', 16: 'it', 19: 'nl', 22: 'pt', 25: 'ru', 29: 'sv', 20: 'no', 6: 'da', 21: 'pl'};
    return mobi ? names[_field(92, 0) & 0x3FF] ?? '' : '';
  }

  // --- Pictures -----------------------------------------------------------

  /// Path of picture [n], counted from zero, or null if it is not a picture.
  String? _picture(int n) {
    if (_firstPicture == _none || n < 0 || _firstPicture + n >= _starts.length) return null;
    final d = record(_firstPicture + n);
    final ext = switch (d) {
      [0xFF, 0xD8, ...] => 'jpg',
      [0x89, 0x50, 0x4E, 0x47, ...] => 'png',
      [0x47, 0x49, 0x46, 0x38, ...] => 'gif',
      [0x52, 0x49, 0x46, 0x46, _, _, _, _, 0x57, 0x45, 0x42, 0x50, ...] => 'webp',
      _ => null,
    };
    if (ext == null) return null;
    final name = 'p$n.$ext';
    _pictures[name] = d;
    return name;
  }

  List<int>? _cover() {
    final d = _details[201]?.firstOrNull;
    if (d == null || d.length != 4 || d.u32(0) == _none) return null;
    return _pictures[_picture(d.u32(0))];
  }

  // --- Text ---------------------------------------------------------------

  Uint8List _text() {
    final compression = head.u16(0), count = head.u16(8);
    final Uint8List Function(Uint8List) unpack = switch (compression) {
      1 => (d) => d,
      2 => unpackPalm,
      17480 => _huffman().unpack,
      _ => throw const ImportException(ImportError.unsupported),
    };
    // Flags for bytes added after the text of every record.
    final flags = _headerLength >= 228 && head.length >= 244 ? head.u16(242) : 0;
    final out = BytesBuilder(copy: false);
    for (var i = 1; i <= count; i++) {
      final part = unpack(_withoutTail(record(i), flags));
      out.add(part);
      if (out.length > limits.unpackedBytes) throw const ImportException(ImportError.tooLarge);
    }
    return out.takeBytes();
  }

  Uint8List _withoutTail(Uint8List d, int flags) {
    var end = d.length;
    for (var f = flags >> 1; f > 0; f >>= 1) {
      if (f & 1 == 0) continue;
      var size = 0;
      for (var i = math.max(0, end - 4); i < end; i++) {
        if (d[i] & 0x80 != 0) size = 0;
        size = size << 7 | d[i] & 0x7F;
      }
      end = math.max(0, end - size);
    }
    if (flags & 1 != 0 && end > 0) end = math.max(0, end - (d[end - 1] & 3) - 1);
    return Uint8List.sublistView(d, 0, end);
  }

  _Huffman _huffman() {
    final first = _field(112), count = _field(116, 0);
    if (count < 2) throw const FormatException();
    return _Huffman(record(first), [for (var i = 1; i < count; i++) record(first + i)], limits.unpackedBytes);
  }

  // --- Books for older Kindles --------------------------------------------

  /// One long page, with chapters divided by page breaks and links that point
  /// at byte positions. One character per byte keeps those positions right.
  ({List<String> documents, Map<String, String> titles}) _classic(Uint8List raw, bool mobi) {
    final text = latin1.decode(raw);
    final cuts = <int>[0];
    final edits = <_Edit>[];
    for (final m in RegExp(r'<\s*/?\s*mbp:pagebreak[^>]*>', caseSensitive: false).allMatches(text)) {
      edits.add((at: m.start, length: m.end - m.start, text: ''));
      if (m.start > cuts.last) cuts.add(m.start);
    }
    int document(int at) => cuts.lastIndexWhere((c) => c <= at);

    final targets = <int>{};
    for (final m in RegExp(r'''\bfilepos\s*=\s*["']?(\d+)["']?''', caseSensitive: false).allMatches(text)) {
      final at = _outside(text, int.parse(m[1]!));
      targets.add(at);
      edits.add((at: m.start, length: m.end - m.start, text: 'href="${_name(document(at))}#at$at"'));
    }
    for (final at in targets) {
      edits.add((at: at, length: 0, text: '<a id="at$at"></a>'));
    }
    for (final m in RegExp(r'''\brecindex\s*=\s*["']?(\d+)["']?''', caseSensitive: false).allMatches(text)) {
      edits.add((at: m.start, length: m.end - m.start, text: 'src="${_picture(int.parse(m[1]!) - 1) ?? ''}"'));
    }
    final titles = <String, String>{};
    if (mobi) {
      for (final e in _contents()) {
        if (e.at != null) titles.putIfAbsent(_name(document(_outside(text, e.at!))), () => e.title);
      }
    }
    return (documents: [for (final d in _divide(text, cuts, edits)) _decode(latin1.encode(d))], titles: titles);
  }

  /// The nearest place at or before [at] that is not inside a tag.
  int _outside(String text, int at) {
    if (at <= 0) return 0;
    if (at >= text.length) return text.length;
    final open = text.lastIndexOf('<', at - 1);
    return open >= 0 && open > text.lastIndexOf('>', at - 1) ? open : at;
  }

  List<String> _divide(String text, List<int> cuts, List<_Edit> edits) {
    edits.sort((a, b) => a.at != b.at ? a.at - b.at : a.length - b.length);
    final out = [for (final _ in cuts) StringBuffer()];
    var doc = 0, from = 0;
    void copy(int to) {
      while (from < to) {
        final next = doc + 1 < cuts.length ? cuts[doc + 1] : text.length;
        if (from >= next && doc + 1 < cuts.length) {
          doc++;
          continue;
        }
        final end = math.min(to, next);
        out[doc].write(text.substring(from, end));
        from = end;
      }
      while (doc + 1 < cuts.length && from >= cuts[doc + 1]) {
        doc++;
      }
    }

    for (final e in edits) {
      if (e.at < from) continue; // overlaps an earlier one
      copy(e.at);
      out[doc].write(e.text);
      from += e.length;
    }
    copy(text.length);
    return [for (final b in out) b.toString()];
  }

  // --- Books for newer Kindles (KF8) --------------------------------------

  /// Pages are stored as an empty frame, with pieces to insert into it.
  ({List<String> documents, Map<String, String> titles}) _modern(Uint8List raw) {
    var text = raw;
    final flows = _field(192), flowCount = _field(196, 0);
    if (flows != _none && flowCount > 1 && record(flows).ascii(0, 4) == 'FDST') {
      final d = record(flows);
      text = Uint8List.sublistView(raw, d.u32(12), math.min(raw.length, d.u32(16))); // the rest is styling
    }
    final pieces = [for (final e in _index(_field(248)).entries) (at: int.parse(String.fromCharCodes(e.name)), length: e.tags[6]![1])];
    final pages = <({int start, String text})>[];
    final owner = <int>[]; // page of every piece
    var next = 0;
    final all = latin1.decode(text);
    for (final e in _index(_field(252)).entries) {
      final start = e.tags[6]![0];
      var from = start + e.tags[6]![1];
      final page = StringBuffer(), frame = all.substring(start, from);
      // Pieces normally follow each other, so positions count earlier pieces.
      var whole = frame;
      for (var i = 0; i < e.tags[1]![0]; i++, next++) {
        final piece = pieces[next];
        final at = (piece.at - start).clamp(0, whole.length);
        whole = whole.substring(0, at) + all.substring(from, from + piece.length) + whole.substring(at);
        from += piece.length;
        owner.add(pages.length);
      }
      page.write(whole);
      pages.add((start: start, text: page.toString()));
    }

    final edits = [for (final _ in pages) <_Edit>[]];
    final anchored = <(int, int)>{};
    (int, int)? place(int piece, int offset) {
      if (piece >= pieces.length || piece >= owner.length) return null;
      final page = owner[piece];
      return (page, _outside(pages[page].text, pieces[piece].at - pages[page].start + offset));
    }

    for (final (i, page) in pages.indexed) {
      for (final m in RegExp(r'kindle:pos:fid:([0-9A-V]+):off:([0-9A-V]+)').allMatches(page.text)) {
        final to = place(int.parse(m[1]!, radix: 32), int.parse(m[2]!, radix: 32));
        if (to != null) anchored.add(to);
        edits[i].add((at: m.start, length: m.end - m.start, text: to == null ? '' : '${_name(to.$1)}#at${to.$2}'));
      }
      for (final m in RegExp(r'kindle:embed:([0-9A-V]+)(?:\?mime=[\w/+.\-]*)?').allMatches(page.text)) {
        edits[i].add((at: m.start, length: m.end - m.start, text: _picture(int.parse(m[1]!, radix: 32) - 1) ?? ''));
      }
    }
    for (final (page, at) in anchored) {
      edits[page].add((at: at, length: 0, text: '<a id="at$at"></a>'));
    }
    final titles = <String, String>{};
    for (final e in _contents()) {
      final to = e.piece == null ? null : place(e.piece![0], e.piece![1]);
      if (to != null) titles.putIfAbsent(_name(to.$1), () => e.title);
    }
    return (
      documents: [
        for (final (i, page) in pages.indexed) _decode(latin1.encode(_divide(page.text, [0], edits[i]).single)),
      ],
      titles: titles,
    );
  }

  // --- Indexes ------------------------------------------------------------

  /// Table of contents. A broken one should not make a readable book unreadable.
  List<({String title, int? at, List<int>? piece})> _contents() {
    try {
      final at = _field(244);
      if (at == _none) return const [];
      final index = _index(at);
      return [
        for (final e in index.entries)
          if (index.text(e.tags[3]?.firstOrNull) case final title when title.isNotEmpty)
            (title: title, at: e.tags[1]?.firstOrNull, piece: e.tags[6]?.length == 2 ? e.tags[6] : null),
      ];
    } catch (_) {
      return const [];
    }
  }

  _Index _index(int first) {
    if (first == _none) throw const FormatException();
    final main = record(first);
    if (main.ascii(0, 4) != 'INDX') throw const FormatException();
    final table = main.u32(4);
    if (main.ascii(table, 4) != 'TAGX') throw const FormatException();
    final controlBytes = main.u32(table + 8);
    final tags = [for (var p = table + 12; p < table + main.u32(table + 4); p += 4) (main[p], main[p + 1], main[p + 2], main[p + 3])];
    final count = main.u32(24);
    final entries = <({List<int> name, Map<int, List<int>> tags})>[];
    for (var r = 1; r <= count; r++) {
      final d = record(first + r);
      final positions = d.u32(20), n = d.u32(24);
      for (var i = 0; i < n; i++) {
        final start = d.u16(positions + 4 + i * 2);
        final name = d.sublist(start + 1, start + 1 + d[start]);
        entries.add((name: name, tags: _tags(d, start + 1 + d[start], controlBytes, tags)));
      }
    }
    final strings = <Uint8List>[for (var i = 0; i < main.u32(52); i++) record(first + count + 1 + i)];
    return _Index(entries, strings, _decode);
  }

  Map<int, List<int>> _tags(Uint8List d, int at, int controlBytes, List<(int, int, int, int)> table) {
    var control = at, p = at + controlBytes;
    int number() {
      var v = 0;
      while (true) {
        final b = d[p++];
        v = v << 7 | b & 0x7F;
        if (b & 0x80 != 0) return v;
      }
    }

    final found = <(int tag, int per, int? count, int? bytes)>[];
    for (final (tag, per, mask, end) in table) {
      if (end == 1) {
        control++;
        continue;
      }
      var value = d[control] & mask;
      if (value == 0) continue;
      if (value == mask && mask & (mask - 1) != 0) {
        found.add((tag, per, null, number()));
      } else {
        for (var m = mask; m & 1 == 0; m >>= 1) {
          value >>= 1;
        }
        found.add((tag, per, value, null));
      }
    }
    final out = <int, List<int>>{};
    for (final (tag, per, count, bytes) in found) {
      final values = out[tag] = [];
      if (count != null) {
        for (var i = 0; i < count * per; i++) {
          values.add(number());
        }
      } else {
        for (final end = p + bytes!; p < end;) {
          values.add(number());
        }
      }
    }
    return out;
  }
}

class _Index {
  _Index(this.entries, this._strings, this._decode);
  final List<({List<int> name, Map<int, List<int>> tags})> entries;
  final List<Uint8List> _strings;
  final String Function(Uint8List) _decode;

  /// A name from the string records; every record covers 64 KiB of positions.
  String text(int? at) {
    if (at == null || at >> 16 >= _strings.length) return '';
    final d = _strings[at >> 16];
    var p = at & 0xFFFF, length = 0;
    while (true) {
      final b = d[p++];
      length = length << 7 | b & 0x7F;
      if (b & 0x80 != 0) break;
    }
    return _decode(Uint8List.sublistView(d, p, p + length)).replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

/// PalmDOC compression: literals, spaces joined to letters, and short copies of
/// earlier text.
Uint8List unpackPalm(Uint8List d) {
  final out = <int>[];
  for (var i = 0; i < d.length;) {
    final c = d[i++];
    if (c >= 1 && c <= 8) {
      final end = math.min(d.length, i + c);
      out.addAll(Uint8List.sublistView(d, i, end));
      i = end;
    } else if (c < 0x80) {
      out.add(c);
    } else if (c >= 0xC0) {
      out
        ..add(0x20)
        ..add(c ^ 0x80);
    } else {
      if (i >= d.length) break;
      final pair = c << 8 | d[i++];
      final back = pair >> 3 & 0x7FF;
      if (back == 0 || back > out.length) throw const FormatException();
      for (var n = (pair & 7) + 3; n > 0; n--) {
        out.add(out[out.length - back]);
      }
    }
  }
  return Uint8List.fromList(out);
}

/// Huffman coded text ("HUFF/CDIC"), where codes stand for phrases that can be
/// coded themselves.
class _Huffman {
  _Huffman(Uint8List huff, List<Uint8List> phrases, this.limit) {
    if (huff.ascii(0, 4) != 'HUFF') throw const FormatException();
    final quick = huff.u32(8), bounds = huff.u32(12);
    for (var i = 0; i < 256; i++) {
      _quick.add(huff.u32(quick + i * 4));
    }
    for (var length = 1; length <= 32; length++) {
      final at = bounds + (length - 1) * 8;
      _low.add(huff.u32(at) << (32 - length));
      _high.add(((huff.u32(at + 4) + 1) << (32 - length)) - 1);
    }
    for (final d in phrases) {
      if (d.ascii(0, 4) != 'CDIC') throw const FormatException();
      final n = math.min(1 << d.u32(12), d.u32(8) - _phrases.length);
      for (var i = 0; i < n; i++) {
        final at = 16 + d.u16(16 + i * 2);
        final size = d.u16(at);
        _phrases.add(Uint8List.sublistView(d, at + 2, at + 2 + (size & 0x7FFF)));
        _plain.add(size & 0x8000 != 0);
      }
    }
  }
  final int limit;
  final _quick = <int>[];
  final _low = <int>[0], _high = <int>[0];
  final _phrases = <Uint8List>[];
  final _plain = <bool>[];

  Uint8List unpack(Uint8List d) => _unpack(d, 0);

  Uint8List _unpack(Uint8List d, int depth) {
    if (depth > 32) throw const FormatException(); // refers to itself
    int byte(int i) => i < d.length ? d[i] : 0;
    final out = BytesBuilder(copy: false);
    final bits = d.length * 8;
    var at = 0;
    while (true) {
      if (at >= bits) break;
      final i = at >> 3, shift = at & 7;
      final wide = byte(i) << 32 | byte(i + 1) << 24 | byte(i + 2) << 16 | byte(i + 3) << 8 | byte(i + 4);
      final code = wide >> (8 - shift) & 0xFFFFFFFF;
      final entry = _quick[code >> 24];
      var length = entry & 0x1F;
      if (length == 0) throw const FormatException();
      var high = ((entry >> 8) + 1 << (32 - length)) - 1;
      if (entry & 0x80 == 0) {
        while (code < _low[length]) {
          if (++length > 32) throw const FormatException();
        }
        high = _high[length];
      }
      at += length;
      if (at > bits) break;
      final n = high - code >> (32 - length);
      if (!_plain[n]) {
        _phrases[n] = _unpack(_phrases[n], depth + 1);
        _plain[n] = true;
      }
      out.add(_phrases[n]);
      if (out.length > limit) throw const ImportException(ImportError.tooLarge);
    }
    return out.takeBytes();
  }
}
