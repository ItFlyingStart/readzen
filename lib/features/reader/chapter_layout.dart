import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' hide TextSpan;
import 'package:flutter/painting.dart' as painting;

import '../../core/text/blocks.dart';
import '../../core/text/segmentation.dart';

@immutable
class ReaderTypography {
  const ReaderTypography({
    this.fontFamily,
    this.fontSize = 18,
    this.lineHeight = 1.6,
    this.margin = 20,
    this.scaler = TextScaler.noScaling,
    this.color = const Color(0xFFF3F4EF),
    this.linkColor = const Color(0xFF75D5BF),
  });
  final String? fontFamily;
  final double fontSize;
  final double lineHeight;
  final double margin;
  final TextScaler scaler;
  final Color color;
  final Color linkColor;

  @override
  bool operator ==(Object other) =>
      other is ReaderTypography &&
      other.fontFamily == fontFamily &&
      other.fontSize == fontSize &&
      other.lineHeight == lineHeight &&
      other.margin == margin &&
      other.scaler == scaler &&
      other.color == color &&
      other.linkColor == linkColor;
  @override
  int get hashCode => Object.hash(fontFamily, fontSize, lineHeight, margin, scaler, color, linkColor);
}

/// One visual line. [start] and [end] are canonical chapter offsets and [top]
/// and [bottom] are measured from the top of the chapter.
class VisualLine {
  const VisualLine(this.block, this.start, this.end, this.top, this.bottom);
  final int block;
  final int start;
  final int end;
  final double top;
  final double bottom;
  TextSpanRange get range => TextSpanRange(start, end);
}

class BlockLayout {
  BlockLayout(this.block, this.top, this.height, this.textOffset, this.painter, this.firstLine, this.lineCount);
  final TextBlock block;
  final double top;
  final double height;

  /// Where the text is painted, relative to the block's top left corner.
  final Offset textOffset;
  final TextPainter? painter;
  final int firstLine;
  final int lineCount;
}

/// Lays out a chapter and maps between pixels, visual lines and text offsets.
///
/// This knows nothing about the lens: moving the lens only repaints, so it can
/// never cause the text to move.
class ChapterLayout {
  ChapterLayout({
    required this.text,
    required List<TextBlock> source,
    required this.width,
    required this.typography,
    this.imageHeight = 260,
  }) {
    var y = 0.0;
    for (final (i, b) in source.indexed) {
      final gap = typography.fontSize * (b.type == BlockType.heading ? 1.0 : 0.45);
      switch (b.type) {
        case BlockType.image:
          blocks.add(BlockLayout(b, y, imageHeight, Offset.zero, null, lines.length, 0));
        case BlockType.separator:
          blocks.add(BlockLayout(b, y, 40, Offset.zero, null, lines.length, 0));
        case BlockType.paragraph || BlockType.heading || BlockType.quote || BlockType.listItem || BlockType.preformatted:
          final indent = b.type == BlockType.quote ? 22.0 : (b.type == BlockType.listItem ? 14.0 : 0.0);
          final painter = _painter(b)..layout(maxWidth: (width - 2 * typography.margin - indent).clamp(40, double.infinity));
          final offset = Offset(typography.margin + (painter.textDirection == TextDirection.ltr ? indent : 0), gap);
          final first = lines.length;
          _addLines(i, b, painter, y + offset.dy);
          blocks.add(BlockLayout(b, y, painter.height + gap * 2, offset, painter, first, lines.length - first));
      }
      y += blocks.last.height;
    }
    height = y;
  }

  final String text;
  final double width;
  final ReaderTypography typography;
  final double imageHeight;
  final blocks = <BlockLayout>[];
  final lines = <VisualLine>[];
  late final double height;

  TextPainter _painter(TextBlock b) {
    final t = typography;
    final heading = b.type == BlockType.heading;
    final base = TextStyle(
      fontFamily: b.type == BlockType.preformatted ? 'monospace' : t.fontFamily,
      fontSize:
          t.fontSize *
          (heading
              ? (b.level <= 1
                    ? 1.5
                    : b.level == 2
                    ? 1.3
                    : 1.12)
              : 1),
      height: heading ? 1.3 : t.lineHeight,
      fontWeight: heading ? FontWeight.w600 : null,
      fontStyle: b.type == BlockType.quote ? FontStyle.italic : null,
      color: t.color,
    );
    // Cut the text wherever any style starts or ends, then combine styles.
    final cuts = {
      b.start,
      b.end,
      for (final s in b.spans) ...[s.start, s.end],
    }.toList()..sort();
    final children = <painting.TextSpan>[
      for (var i = 0; i + 1 < cuts.length; i++) painting.TextSpan(text: text.substring(cuts[i], cuts[i + 1]), style: _style(b, cuts[i])),
    ];
    final content = text.substring(b.start, b.end);
    return TextPainter(
      text: painting.TextSpan(style: base, children: children),
      textDirection: isRtl(content) ? TextDirection.rtl : TextDirection.ltr,
      textScaler: t.scaler,
    );
  }

  TextStyle? _style(TextBlock b, int at) {
    final on = b.spans.where((s) => at >= s.start && at < s.end);
    if (on.isEmpty) return null;
    final link = on.any((s) => s.link != null);
    return TextStyle(
      fontWeight: on.any((s) => s.bold) ? FontWeight.bold : null,
      fontStyle: on.any((s) => s.italic) ? FontStyle.italic : null,
      color: link ? typography.linkColor : null,
      decoration: link ? TextDecoration.underline : null,
    );
  }

  void _addLines(int index, TextBlock b, TextPainter painter, double top) {
    final metrics = painter.computeLineMetrics();
    final length = b.end - b.start;
    var pos = 0;
    var y = top;
    for (final (i, m) in metrics.indexed) {
      var end = painter.getLineBoundary(TextPosition(offset: pos)).end;
      if (end <= pos) end = pos;
      if (end < length && text.codeUnitAt(b.start + end) == 0x0A) end++;
      if (i == metrics.length - 1 || end > length) end = length;
      lines.add(VisualLine(index, b.start + pos, b.start + end, y, y + m.height));
      y += m.height;
      pos = end;
    }
  }

  /// The line containing [offset]; between lines, the nearest one before it.
  int lineAtOffset(int offset) {
    if (lines.isEmpty) return -1;
    var lo = 0, hi = lines.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].start <= offset) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo == 0 ? 0 : lo - 1;
  }

  /// The line at vertical position [y], or the closest one.
  int lineAtY(double y) {
    if (lines.isEmpty) return -1;
    var lo = 0, hi = lines.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].bottom <= y) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    if (lo >= lines.length) return lines.length - 1;
    if (lo > 0 && lines[lo].top > y && y - lines[lo - 1].bottom < lines[lo].top - y) return lo - 1;
    return lo;
  }

  int blockAtY(double y) {
    final i = blocks.indexWhere((b) => y < b.top + b.height);
    return i < 0 ? blocks.length - 1 : i;
  }

  /// Text offset under a point given in chapter coordinates.
  int? offsetAt(Offset point) {
    if (blocks.isEmpty) return null;
    final b = blocks[blockAtY(point.dy)];
    final painter = b.painter;
    if (painter == null) return null;
    final local = point - Offset(b.textOffset.dx, b.top + b.textOffset.dy);
    return b.block.start + painter.getPositionForOffset(local).offset;
  }

  /// The word nearest to a point, or null where there is no text.
  TextSpanRange? wordAt(Offset point) {
    final o = offsetAt(point);
    if (o == null) return null;
    final b = blocks[blockAtY(point.dy)];
    // At the end of a line or paragraph, take the word before it.
    for (final at in [o, o - 1, o - 2]) {
      if (at < b.block.start || at >= b.block.end) continue;
      final w = b.painter!.getWordBoundary(TextPosition(offset: at - b.block.start));
      final word = TextSpanRange(b.block.start + w.start, b.block.start + w.end);
      if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(text.substring(word.start, word.end))) return word;
    }
    return null;
  }

  /// Box of the first or last character of a range, in chapter coordinates.
  Rect? edgeOf(TextSpanRange r, {required bool end}) {
    final at = end ? r.end - 1 : r.start;
    final line = lineAtOffset(at);
    if (line < 0) return null;
    final b = blocks[lines[line].block];
    final boxes = boxesFor(b, TextSpanRange(at, at + 1));
    return boxes.isEmpty ? null : boxes.first.shift(Offset(0, b.top));
  }

  /// Splits the chapter into pages of at most [height], as a top and bottom in
  /// chapter coordinates. Lines and pictures are never cut in two.
  List<(double, double)> pages(double height) {
    final rows = [
      for (final b in blocks)
        if (b.lineCount == 0)
          (b.top, b.top + b.height, false)
        else
          for (final l in lines.getRange(b.firstLine, b.firstLine + b.lineCount)) (l.top, l.bottom, b.block.type == BlockType.heading),
    ];
    final pages = <(double, double)>[];
    for (var i = 0; i < rows.length;) {
      final top = pages.isEmpty ? 0.0 : rows[i].$1;
      var end = i + 1;
      while (end < rows.length && rows[end].$2 - top <= height) {
        end++;
      }
      if (end < rows.length) {
        // A heading moves along with the text below it.
        var keep = end;
        while (keep > i && rows[keep - 1].$3) {
          keep--;
        }
        if (keep > i) end = keep;
      }
      pages.add((top, rows[end - 1].$2));
      i = end;
    }
    return pages.isEmpty ? [(0, this.height)] : pages;
  }

  /// First and last line completely between two heights; null when there is none.
  (int, int)? linesBetween(double top, double bottom) {
    if (lines.isEmpty) return null;
    var first = lineAtY(top), last = lineAtY(bottom);
    if (lines[first].top < top - 0.5) first++;
    if (lines[last].bottom > bottom + 0.5) last--;
    return first > last ? null : (first, last);
  }

  /// Top of the line, or of the picture, at [offset].
  double topOf(int offset) {
    final b = blocks.lastWhere((b) => b.block.start <= offset, orElse: () => blocks.first);
    return b.lineCount == 0 ? b.top : lines[lineAtOffset(offset)].top;
  }

  String? linkAt(Offset point) {
    final o = offsetAt(point);
    if (o == null) return null;
    final b = blocks[blockAtY(point.dy)];
    if (!boxesFor(b, TextSpanRange(b.block.start, b.block.end)).any((r) => r.inflate(8).contains(point - Offset(0, b.top)))) return null;
    return b.block.spans.where((s) => s.link != null && o >= s.start && o < s.end).firstOrNull?.link;
  }

  /// Boxes for a chapter range within one block, relative to the block's top.
  List<Rect> boxesFor(BlockLayout b, TextSpanRange r) {
    final painter = b.painter;
    final s = r.start < b.block.start ? b.block.start : r.start;
    final e = r.end > b.block.end ? b.block.end : r.end;
    if (painter == null || e <= s) return const [];
    return [
      for (final box in painter.getBoxesForSelection(
        TextSelection(baseOffset: s - b.block.start, extentOffset: e - b.block.start),
        boxHeightStyle: ui.BoxHeightStyle.max,
      ))
        box.toRect().shift(b.textOffset),
    ];
  }

  void dispose() {
    for (final b in blocks) {
      b.painter?.dispose();
    }
  }
}

/// Direction of the first strongly directional letter.
bool isRtl(String s) {
  final m = RegExp(r'\p{L}', unicode: true).firstMatch(s);
  if (m == null) return false;
  final c = m.group(0)!.runes.first;
  return (c >= 0x0590 && c <= 0x08FF) || (c >= 0xFB1D && c <= 0xFDFF) || (c >= 0xFE70 && c <= 0xFEFF);
}
