import 'dart:convert';
import 'dart:typed_data';

/// Writes small Kindle files for tests, following the public description of the
/// format. It shares no code with the reader.

List<int> _n16(int v) => [v >> 8 & 0xFF, v & 0xFF];
List<int> _n32(int v) => [..._n16(v >> 16 & 0xFFFF), ..._n16(v & 0xFFFF)];

/// Smallest PNG: one pixel.
final onePixel = base64.decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

enum Packing { none, palm, huffman }

List<int> packPalm(List<int> d) {
  final out = <int>[];
  for (var i = 0; i < d.length;) {
    var best = 0, back = 0;
    for (var j = i - 1; j >= 0 && i - j <= 2047; j--) {
      var n = 0;
      while (n < 10 && i + n < d.length && d[j + n] == d[i + n]) {
        n++;
      }
      if (n > best) (best, back) = (n, i - j);
    }
    if (best >= 3) {
      out.addAll(_n16(0x8000 | back << 3 | best - 3));
      i += best;
    } else if (d[i] == 0x20 && i + 1 < d.length && d[i + 1] >= 0x40 && d[i + 1] < 0x80) {
      out.add(d[i + 1] ^ 0x80);
      i += 2;
    } else if (d[i] == 0 || d[i] >= 9 && d[i] < 0x80) {
      out.add(d[i++]);
    } else {
      out.addAll([1, d[i++]]);
    }
  }
  return out;
}

/// Phrase 0 and 1 have codes of nine bits, the others of eight. Phrase 0 is
/// itself coded, and stands for "the ".
({List<List<int>> records, List<int> Function(List<int>) pack}) _huffman() {
  // Codes 1 to 255 stand for phrases 256 down to 2; phrase p is byte p - 2.
  int code(int byte) => 257 - (byte + 2);
  final quick = [for (var c = 0; c < 256; c++) c == 0 ? 9 : 257 << 8 | 0x80 | 8];
  final huff = [
    ...ascii.encode('HUFF'), ..._n32(24), ..._n32(24), ..._n32(24 + 1024), ..._n32(0), ..._n32(0), //
    for (final q in quick) ..._n32(q),
    for (var length = 1; length <= 32; length++) ...[
      ..._n32(length < 9 ? 0xFFFFFFFF >> (32 - length) : 0),
      ..._n32(length == 9 ? 1 : 0),
    ],
  ];
  final phrases = <(List<int>, bool)>[
    ([for (final c in ascii.encode('the ')) code(c)], false),
    ([0xFF], true),
    for (var b = 0; b < 255; b++) ([b], true),
  ];
  List<int> cdic(List<(List<int>, bool)> part) {
    final offsets = <int>[], body = <int>[];
    for (final (d, plain) in part) {
      offsets.add(part.length * 2 + body.length);
      body.addAll([..._n16(d.length | (plain ? 0x8000 : 0)), ...d]);
    }
    return [...ascii.encode('CDIC'), ..._n32(16), ..._n32(phrases.length), ..._n32(7), for (final o in offsets) ..._n16(o), ...body];
  }

  List<int> pack(List<int> d) {
    final bits = StringBuffer();
    final the = ascii.encode('the ');
    for (var i = 0; i < d.length; i++) {
      if (i + 4 <= d.length && [for (var k = 0; k < 4; k++) d[i + k] == the[k]].every((x) => x)) {
        bits.write('000000001');
        i += 3;
      } else if (d[i] == 0xFF) {
        bits.write('000000000');
      } else {
        bits.write(code(d[i]).toRadixString(2).padLeft(8, '0'));
      }
    }
    // Filled up with the start of a longer code, which must be ignored.
    final s = bits.toString().padRight((bits.length + 7) ~/ 8 * 8, '0');
    return [for (var i = 0; i < s.length; i += 8) int.parse(s.substring(i, i + 8), radix: 2)];
  }

  return (
    records: [
      huff,
      for (var i = 0; i < phrases.length; i += 128) cdic(phrases.sublist(i, i + 128 > phrases.length ? phrases.length : i + 128)),
    ],
    pack: pack,
  );
}

List<int> _forward(int v) {
  final out = [v & 0x7F | 0x80];
  for (v >>= 7; v > 0; v >>= 7) {
    out.insert(0, v & 0x7F);
  }
  return out;
}

typedef TestEntry = ({String name, Map<int, List<int>> tags});

/// An index with one data record. [tags] lists (tag, values per entry, mask).
List<List<int>> _index(List<(int, int, int)> tags, List<TestEntry> entries, [List<int> strings = const []]) {
  final tagx = [
    for (final (t, n, mask) in tags) ...[t, n, mask, 0],
    0, 0, 0, 1,
  ];
  List<int> header(int idxt, int count, int stringRecords) => [
    ...ascii.encode('INDX'), ..._n32(192), ..._n32(0), ..._n32(0), ..._n32(0), ..._n32(idxt), ..._n32(count), //
    ..._n32(65001), ..._n32(9), ..._n32(entries.length), ..._n32(0), ..._n32(0), ..._n32(0), ..._n32(stringRecords),
    ...List.filled(192 - 56, 0),
  ];
  final offsets = <int>[], body = <int>[];
  for (final e in entries) {
    offsets.add(192 + body.length);
    var control = 0;
    final values = <int>[];
    for (final (t, per, mask) in tags) {
      final v = e.tags[t];
      if (v == null) continue;
      control |= (v.length ~/ per) * (mask & -mask) & mask;
      values.addAll(v.expand(_forward));
    }
    body.addAll([e.name.length, ...ascii.encode(e.name), control, ...values]);
  }
  return [
    [...header(0, 1, strings.isEmpty ? 0 : 1), ...ascii.encode('TAGX'), ..._n32(12 + tagx.length), ..._n32(1), ...tagx],
    [...header(192 + body.length, entries.length, 0), ...body, ...ascii.encode('IDXT'), for (final o in offsets) ..._n16(o)],
    if (strings.isNotEmpty) strings,
  ];
}

class TestStrings {
  final bytes = <int>[];
  int add(String s) {
    final at = bytes.length, d = utf8.encode(s);
    bytes.addAll([..._forward(d.length), ...d]);
    return at;
  }
}

Uint8List _file(
  List<int> text, {
  required int version,
  required Packing packing,
  required String title,
  required List<(int, List<int>)> details,
  required bool latin,
  bool drm = false,
  bool tails = false,
  List<List<int>> images = const [],
  List<List<int>>? contents,
  List<List<int>>? pieces,
  List<List<int>>? frames,
}) {
  final huffman = packing == Packing.huffman ? _huffman() : null;
  final records = <List<int>>[];
  for (var i = 0; i < text.length; i += 4096) {
    var end = i + 4096 > text.length ? text.length : i + 4096;
    final part = text.sublist(i, end);
    records.add([
      ...switch (packing) {
        Packing.none => part,
        Packing.palm => packPalm(part),
        Packing.huffman => huffman!.pack(part),
      },
      // Bytes after the text: none of a split letter, then an entry of 5 bytes.
      if (tails) ...[0, 1, 2, 3, 4, 0x85],
    ]);
  }
  final count = records.length;
  int add(List<List<int>>? r) {
    if (r == null || r.isEmpty) return 0xFFFFFFFF;
    records.addAll(r);
    return records.length - r.length + 1;
  }

  final huffAt = add(huffman?.records), contentsAt = add(contents), piecesAt = add(pieces), framesAt = add(frames), imagesAt = add(images);
  final exth = [
    for (final (id, d) in details) ...[..._n32(id), ..._n32(d.length + 8), ...d],
  ];
  final name = latin ? latin1.encode(title) : utf8.encode(title);
  const length = 264;
  final h = List.filled(16 + length, 0);
  void at(int p, List<int> d) => h.setRange(p, p + d.length, d);
  at(0, _n16(switch (packing) { Packing.none => 1, Packing.palm => 2, Packing.huffman => 17480 }));
  at(4, _n32(text.length));
  at(8, _n16(count));
  at(10, _n16(4096));
  at(12, _n16(drm ? 2 : 0));
  at(16, ascii.encode('MOBI'));
  at(20, _n32(length));
  at(24, _n32(2));
  at(28, _n32(latin ? 1252 : 65001));
  at(36, _n32(version));
  at(84, _n32(16 + length + 12 + exth.length));
  at(88, _n32(name.length));
  at(92, _n32(0x0413)); // Dutch
  at(108, _n32(imagesAt));
  at(112, _n32(huffAt));
  at(116, _n32(huffman?.records.length ?? 0));
  at(128, _n32(0x40));
  at(192, _n32(0xFFFFFFFF));
  at(242, _n16(tails ? 3 : 0));
  at(244, _n32(contentsAt));
  at(248, _n32(piecesAt));
  at(252, _n32(framesAt));
  final first = [...h, ...ascii.encode('EXTH'), ..._n32(12 + exth.length), ..._n32(details.length), ...exth, ...name, 0, 0];

  final all = [first, ...records];
  var position = 78 + all.length * 8 + 2;
  return Uint8List.fromList([
    ...ascii.encode('test'.padRight(32, '\u0000')), ...List.filled(28, 0), ...ascii.encode('BOOKMOBI'), ...List.filled(8, 0), ..._n16(all.length), //
    for (final (i, r) in all.indexed) ...[
      ..._n32(position),
      ..._n32(() {
        position += r.length;
        return i * 2;
      }()),
    ],
    0, 0,
    for (final r in all) ...r,
  ]);
}

/// A book for older Kindles. `{link:x}` in [body] becomes the position of `{at:x}`.
Uint8List buildMobi(
  String body, {
  String title = 'The Quiet Path',
  Packing packing = Packing.palm,
  bool latin = false,
  bool drm = false,
  bool tails = false,
  List<String> authors = const ['A. Writer'],
  List<String> subjects = const [],
  Map<String, String> contents = const {},
}) {
  List<int> encode(String s) => latin ? latin1.encode(s) : utf8.encode(s);
  final marks = <String, int>{};
  // Links take ten digits, so their size is known before their value.
  var plain = body.replaceAll(RegExp(r'\{link:\w+\}'), '0000000000');
  for (final m in RegExp(r'\{at:(\w+)\}').allMatches(plain).toList()) {
    marks[m[1]!] = encode(plain.substring(0, plain.indexOf(m[0]!))).length;
    plain = plain.replaceFirst(m[0]!, '');
  }
  final text = body
      .replaceAll(RegExp(r'\{at:\w+\}'), '')
      .replaceAllMapped(RegExp(r'\{link:(\w+)\}'), (m) => '${marks[m[1]!]}'.padLeft(10, '0'));
  final strings = TestStrings();
  final entries = [
    for (final e in contents.entries) (name: '${marks[e.key]}', tags: {1: [marks[e.key]!], 3: [strings.add(e.value)]}),
  ];
  return _file(
    encode(text),
    version: 6,
    packing: packing,
    title: title,
    latin: latin,
    drm: drm,
    tails: tails,
    details: [
      for (final a in authors) (100, encode(a)),
      for (final s in subjects) (105, encode(s)),
      (201, _n32(0)),
    ],
    images: [onePixel],
    contents: contents.isEmpty ? null : _index([(1, 1, 1), (3, 1, 2)], entries, strings.bytes),
  );
}

/// A book for newer Kindles. Every page is a frame with pieces to put in it.
Uint8List buildAzw3(List<List<String>> pages, {Packing packing = Packing.huffman, Map<String, (int, int)> contents = const {}}) {
  const open = '<html><head><title>x</title></head><body>', close = '</body></html>';
  final text = <int>[], frames = <TestEntry>[], pieces = <TestEntry>[];
  for (final (i, page) in pages.indexed) {
    final start = text.length;
    frames.add((name: 'SKEL${'$i'.padLeft(10, '0')}', tags: {1: [page.length], 6: [start, open.length + close.length]}));
    text.addAll(utf8.encode(open + close));
    var at = start + open.length;
    for (final piece in page) {
      final d = utf8.encode(piece);
      pieces.add((name: '$at'.padLeft(10, '0'), tags: {3: [i], 6: [0, d.length]}));
      text.addAll(d);
      at += d.length;
    }
  }
  final strings = TestStrings();
  final entries = [
    for (final (i, e) in contents.entries.indexed) (name: '$i', tags: {3: [strings.add(e.key)], 6: [e.value.$1, e.value.$2]}),
  ];
  return _file(
    text,
    version: 8,
    packing: packing,
    title: 'File name',
    latin: false,
    details: [(503, utf8.encode('The New Path')), (100, utf8.encode('A. Writer')), (524, utf8.encode('en-GB')), (201, _n32(0))],
    images: [onePixel],
    contents: contents.isEmpty ? null : _index([(3, 1, 1), (6, 2, 2)], entries, strings.bytes),
    pieces: _index([(3, 1, 1), (6, 2, 2)], pieces),
    frames: _index([(1, 1, 3), (6, 2, 12)], frames),
  );
}
