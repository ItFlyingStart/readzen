import 'dart:convert';

enum BlockType { paragraph, heading, quote, listItem, preformatted, image, separator }

/// Inline formatting. Offsets are UTF-16 offsets into the chapter text.
class InlineSpan {
  const InlineSpan(this.start, this.end, {this.bold = false, this.italic = false, this.link});
  final int start;
  final int end;
  final bool bold;
  final bool italic;

  /// Internal link target as `chapterOrdinal:offset`.
  final String? link;

  Map<String, Object?> toJson() => {
    's': start,
    'e': end,
    if (bold) 'b': 1,
    if (italic) 'i': 1,
    if (link != null) 'l': link,
  };
  static InlineSpan fromJson(Map<String, dynamic> j) => InlineSpan(
    j['s'] as int,
    j['e'] as int,
    bold: j['b'] == 1,
    italic: j['i'] == 1,
    link: j['l'] as String?,
  );
}

/// A block of a chapter. [start] and [end] delimit its text in the chapter's
/// canonical string; blocks are separated there by a single newline.
class TextBlock {
  const TextBlock(
    this.type,
    this.start,
    this.end, {
    this.level = 0,
    this.spans = const [],
    this.image,
    this.alt = '',
  });
  final BlockType type;
  final int start;
  final int end;
  final int level;
  final List<InlineSpan> spans;

  /// File name inside the book's image folder.
  final String? image;
  final String alt;

  Map<String, Object?> toJson() => {
    't': type.name,
    's': start,
    'e': end,
    if (level != 0) 'l': level,
    if (spans.isNotEmpty) 'x': [for (final s in spans) s.toJson()],
    if (image != null) 'i': image,
    if (alt.isNotEmpty) 'a': alt,
  };
  static TextBlock fromJson(Map<String, dynamic> j) => TextBlock(
    BlockType.values.byName(j['t'] as String),
    j['s'] as int,
    j['e'] as int,
    level: (j['l'] as int?) ?? 0,
    spans: [for (final s in (j['x'] as List?) ?? const []) InlineSpan.fromJson(s as Map<String, dynamic>)],
    image: j['i'] as String?,
    alt: (j['a'] as String?) ?? '',
  );
}

String encodeBlocks(List<TextBlock> blocks) => jsonEncode([for (final b in blocks) b.toJson()]);
List<TextBlock> decodeBlocks(String json) => [
  for (final b in jsonDecode(json) as List) TextBlock.fromJson(b as Map<String, dynamic>),
];

class ParsedChapter {
  const ParsedChapter({this.title, required this.text, required this.blocks});
  final String? title;
  final String text;
  final List<TextBlock> blocks;
}

class ParsedBook {
  const ParsedBook({
    required this.title,
    this.author = '',
    this.language = '',
    this.subjects = const [],
    required this.format,
    required this.chapters,
    this.images = const {},
    this.cover,
  });
  final String title;
  final String author;

  /// Primary language subtag such as `en`, or empty when unknown.
  final String language;

  /// Genres and topics stated in the file.
  final List<String> subjects;
  final String format;
  final List<ParsedChapter> chapters;
  final Map<String, List<int>> images;
  final List<int>? cover;
}

enum ImportError { unsupported, malformed, drm, tooLarge, unsafe, empty, storage }

class ImportException implements Exception {
  const ImportException(this.error);
  final ImportError error;
  @override
  String toString() => 'ImportException(${error.name})';
}
