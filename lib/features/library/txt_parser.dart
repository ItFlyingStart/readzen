import 'dart:convert';
import 'dart:typed_data';

import '../../core/text/blocks.dart';

const _cp1252 = [
  0x20AC, 0x81, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021, 0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0x8D, 0x017D, 0x8F, //
  0x90, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014, 0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0x9D, 0x017E, 0x0178,
];

/// Decodes UTF-8 or UTF-16 with BOM, then strict UTF-8, then Windows-1252.
///
/// With [windows] the text is known to be Windows-1252.
String decodeText(Uint8List b, {bool windows = false}) {
  if (windows) return _windows1252(b);
  if (b.length >= 2 && ((b[0] == 0xFF && b[1] == 0xFE) || (b[0] == 0xFE && b[1] == 0xFF))) {
    final big = b[0] == 0xFE;
    return String.fromCharCodes([
      for (var i = 2; i + 1 < b.length; i += 2) big ? b[i] << 8 | b[i + 1] : b[i + 1] << 8 | b[i],
    ]);
  }
  try {
    final s = utf8.decode(b);
    return s.startsWith('\uFEFF') ? s.substring(1) : s;
  } on FormatException {
    return _windows1252(b);
  }
}

String _windows1252(Uint8List b) => String.fromCharCodes([for (final c in b) c >= 0x80 && c < 0xA0 ? _cp1252[c - 0x80] : c]);

final _chapterHeading = RegExp(
  r'^(?:chapter|hoofdstuk|part|deel|book|boek|prologue|proloog|epilogue|epiloog)\b[^\n]{0,60}$',
  caseSensitive: false,
);

ParsedBook parseTxt(Uint8List bytes, {required String fallbackTitle, int maxBytes = 30 * 1024 * 1024, int softChapter = 30000}) {
  if (bytes.length > maxBytes) throw const ImportException(ImportError.tooLarge);
  final text = decodeText(bytes).replaceAll('\r\n', '\n').replaceAll('\r', '\n').replaceAll('\u00AD', '');
  if (text.trim().isEmpty) throw const ImportException(ImportError.empty);
  final nul = '\u0000'.allMatches(text.length > 4096 ? text.substring(0, 4096) : text).length;
  if (nul > 0) throw const ImportException(ImportError.unsupported); // binary data

  final hasBlankLines = RegExp(r'\n[ \t]*\n').hasMatch(text.trim());
  final paragraphs = (hasBlankLines ? text.split(RegExp(r'\n[ \t]*\n+')) : text.split('\n'))
      .map((s) => s.replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((s) => s.isNotEmpty);

  final chapters = <ParsedChapter>[];
  var buffer = StringBuffer();
  var blocks = <TextBlock>[];
  String? title;
  void flush() {
    if (blocks.isNotEmpty) chapters.add(ParsedChapter(title: title, text: buffer.toString(), blocks: blocks));
    buffer = StringBuffer();
    blocks = [];
    title = null;
  }

  for (final para in paragraphs) {
    final heading = _chapterHeading.hasMatch(para) && !RegExp(r'[,;]$').hasMatch(para);
    if (heading && blocks.any((b) => b.type != BlockType.heading) || buffer.length > softChapter) flush();
    if (heading) title ??= para;
    if (buffer.isNotEmpty) buffer.write('\n');
    final start = buffer.length;
    buffer.write(para);
    blocks.add(TextBlock(heading ? BlockType.heading : BlockType.paragraph, start, buffer.length, level: heading ? 2 : 0));
  }
  flush();
  return ParsedBook(title: fallbackTitle, format: 'txt', chapters: chapters);
}
