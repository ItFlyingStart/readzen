import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/settings/prefs.dart';
import '../../core/text/blocks.dart';
import '../../core/text/segmentation.dart';
import '../../core/theme/app_theme.dart';
import 'chapter_layout.dart';
import 'reader_controller.dart';

/// The page: laid-out text, the focus lens painted over it, and its handle.
class ReaderView extends StatefulWidget {
  const ReaderView({
    super.key,
    required this.controller,
    required this.settings,
    required this.imagePath,
    required this.onToggleControls,
    required this.onBlockMenu,
  });
  final ReaderController controller;
  final ReaderSettings settings;
  final String Function(String name) imagePath;
  final VoidCallback onToggleControls;
  final void Function(TextBlock block, int offset) onBlockMenu;

  @override
  State<ReaderView> createState() => _ReaderViewState();
}

const _topPad = 24.0;

class _ReaderViewState extends State<ReaderView> {
  ChapterLayout? _layout;
  OpenChapter? _chapter;
  ScrollController _scroll = ScrollController();
  double _viewport = 0;
  int _generation = 0;
  double _dragY = 0;

  ReaderController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.reveal = _reveal;
  }

  @override
  void dispose() {
    c.reveal = null;
    _scroll.dispose();
    _layout?.dispose();
    super.dispose();
  }

  double get _offset => _scroll.hasClients ? _scroll.offset : _scroll.initialScrollOffset;

  void _ensureLayout(double width, ReaderTypography typography) {
    final chapter = c.chapter!;
    final old = _layout;
    if (old != null && identical(_chapter, chapter) && old.width == width && old.typography == typography) return;
    final layout = ChapterLayout(text: chapter.text, source: chapter.blocks, width: width, typography: typography);
    final line = layout.lineAtOffset(c.offset);
    final top = c.offset == 0 || line < 0
        ? 0.0
        : layout.lines[line].top + (widget.settings.lens ? _topPad - _viewport * 0.35 : 0);
    final oldScroll = _scroll;
    _scroll = ScrollController(initialScrollOffset: math.max(0, math.min(top, layout.height)));
    _layout = layout;
    _chapter = chapter;
    _generation++;
    c.attach(layout);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldScroll.dispose();
      old?.dispose();
      if (!mounted) return;
      _reportVisible();
      c.layoutChanged();
    });
  }

  void _reportVisible() {
    final l = _layout;
    if (l == null || l.lines.isEmpty || !_scroll.hasClients) return;
    final top = _offset - _topPad, bottom = top + _viewport;
    var first = l.lineAtY(top), last = l.lineAtY(bottom);
    if (l.lines[first].top < top - 1 && first < last) first++;
    if (l.lines[last].bottom > bottom + 1 && last > first) last--;
    c.onVisible(TextSpanRange(l.lines[first].start, l.lines[last].end));
  }

  void _reveal(int line) {
    final l = _layout;
    if (l == null || !_scroll.hasClients) return;
    final v = l.lines[line];
    final y = v.top + _topPad - _offset;
    final height = v.bottom - v.top;
    if (y >= _viewport * 0.12 && y + height <= _viewport * 0.72) return;
    final p = _scroll.position;
    final target = (v.top + _topPad - _viewport * 0.3).clamp(p.minScrollExtent, p.maxScrollExtent);
    if ((target - _offset).abs() < 1) return;
    if (context.reducedMotion || (target - _offset).abs() > _viewport * 2) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
    }
  }

  void _tap(Offset local) {
    final l = _layout!;
    final point = local + Offset(0, _offset - _topPad);
    if (point.dy > l.height) return;
    final link = l.linkAt(point);
    if (link != null) {
      final [chapter, offset] = link.split(':').map(int.parse).toList();
      c.goTo(chapter, offset);
      return;
    }
    if (!c.lensOn) return widget.onToggleControls();
    final line = l.lineAtY(point.dy);
    line == c.lensLine ? widget.onToggleControls() : c.select(line);
  }

  void _menuAt(Offset local) {
    final l = _layout!;
    final y = local.dy + _offset - _topPad;
    if (y < 0 || y > l.height) return;
    final b = l.blocks[l.blockAtY(y)];
    if (b.painter == null) return;
    widget.onBlockMenu(b.block, l.lines[l.lineAtY(y)].start);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final palette = ReaderPalette.of(s.palette);
    final typography = ReaderTypography(
      fontFamily: s.serif ? Fonts.book : Fonts.ui,
      fontSize: s.fontSize,
      lineHeight: s.lineHeight,
      margin: s.margin,
      scaler: MediaQuery.textScalerOf(context),
      color: palette.text,
      linkColor: palette.link,
    );
    return LayoutBuilder(
      builder: (context, box) {
        _viewport = box.maxHeight;
        _ensureLayout(box.maxWidth, typography);
        final layout = _layout!;
        final footer = 150.0 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2);
        return Listener(
          onPointerDown: (_) {
            c.touch();
            c.stopAuto();
          },
          child: Stack(
            children: [
              NotificationListener<ScrollUpdateNotification>(
                onNotification: (_) {
                  _reportVisible();
                  return false;
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (d) => _tap(d.localPosition),
                  onLongPressStart: (d) => _menuAt(d.localPosition),
                  child: ListView.builder(
                    key: ValueKey(_generation),
                    controller: _scroll,
                    padding: const EdgeInsets.only(top: _topPad),
                    itemCount: layout.blocks.length + 1,
                    itemExtentBuilder: (i, _) => i < layout.blocks.length ? layout.blocks[i].height : (i == layout.blocks.length ? footer : null),
                    itemBuilder: (context, i) => i == layout.blocks.length ? _footer(context) : _block(layout, i, palette),
                  ),
                ),
              ),
              if (s.lens) _handle(palette),
            ],
          ),
        );
      },
    );
  }

  Widget _footer(BuildContext context) => Center(
    child: FilledButton.icon(
      onPressed: c.nextChapter,
      icon: Icon(c.hasNext ? Icons.arrow_forward : Icons.task_alt),
      label: Text(c.hasNext ? context.l.nextChapter : context.l.finishBook),
    ),
  );

  Widget _block(ChapterLayout layout, int i, ReaderPalette palette) {
    final b = layout.blocks[i];
    if (b.block.type == BlockType.separator) {
      return ExcludeSemantics(child: Center(child: Container(width: 60, height: 1.5, color: palette.text.withValues(alpha: 0.4))));
    }
    if (b.block.image case final image?) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        child: Image.file(
          File(widget.imagePath(image)),
          fit: BoxFit.contain,
          semanticLabel: b.block.alt.isEmpty ? null : b.block.alt,
          excludeFromSemantics: b.block.alt.isEmpty,
          errorBuilder: (_, _, _) => Center(child: Text(b.block.alt, style: TextStyle(color: palette.text))),
        ),
      );
    }
    return Semantics(
      container: true,
      header: b.block.type == BlockType.heading,
      label: layout.text.substring(b.block.start, b.block.end),
      textDirection: b.painter!.textDirection,
      onTap: () => c.select(b.firstLine),
      onLongPress: () => widget.onBlockMenu(b.block, b.block.start),
      onLongPressHint: context.l.paragraphOptions,
      child: CustomPaint(painter: _BlockPainter(layout, i, c.marks, palette, widget.settings), size: Size.infinite),
    );
  }

  Widget _handle(ReaderPalette palette) => ListenableBuilder(
    listenable: Listenable.merge([_scroll, c.marks]),
    builder: (context, _) {
      final line = c.lensLine;
      if (line < 0) return const SizedBox.shrink();
      final v = _layout!.lines[line];
      final y = (v.top + v.bottom) / 2 + _topPad - _offset;
      if (y < 0 || y > _viewport) return const SizedBox.shrink();
      return Positioned(
        right: 0,
        top: y - 24,
        // Screen readers use the step buttons below the page instead.
        child: ExcludeSemantics(
          child: GestureDetector(
            key: const Key('lens-handle'),
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: (_) => _dragY = y,
            onVerticalDragUpdate: (d) {
              _dragY = (_dragY + d.delta.dy).clamp(0, _viewport);
              final to = _layout!.lineAtY(_dragY + _offset - _topPad);
              if (to != c.lensLine) c.select(to);
            },
            child: SizedBox.square(
              dimension: 48,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: 18,
                  height: 34,
                  decoration: BoxDecoration(
                    color: palette.marker,
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(10)),
                  ),
                  child: Icon(Icons.unfold_more, size: 16, color: palette.background),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Opacity of the veil over a line [distance] lines away from the lens.
double veil(int distance, int radius, double dimming) {
  final d = distance - radius;
  return d <= 0 ? 0 : dimming * math.min(1, 0.4 + 0.2 * d);
}

class _BlockPainter extends CustomPainter {
  _BlockPainter(this.layout, this.index, this.marks, this.palette, this.settings) : super(repaint: marks);
  final ChapterLayout layout;
  final int index;
  final ValueNotifier<ReaderMarks> marks;
  final ReaderPalette palette;
  final ReaderSettings settings;

  @override
  void paint(Canvas canvas, Size size) {
    final b = layout.blocks[index];
    final m = marks.value;
    final focus = m.lens == null ? -1 : layout.lineAtOffset(m.lens!);
    final fill = Paint();
    final edge = layout.typography.margin;

    if (focus >= b.firstLine && focus < b.firstLine + b.lineCount) {
      final v = layout.lines[focus];
      final rect = Rect.fromLTRB(
        edge - 10,
        v.top - b.top - settings.lensPadding,
        size.width - edge + 10,
        v.bottom - b.top + settings.lensPadding,
      );
      final shape = RRect.fromRectAndRadius(rect, const Radius.circular(8));
      if (settings.tint) canvas.drawRRect(shape, fill..color = palette.highlight);
      canvas
        ..drawRRect(
          shape,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = palette.marker,
        )
        // The bar marks the line by shape, so it does not depend on colour.
        ..drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(rect.left, rect.top, 4, rect.height), const Radius.circular(2)),
          fill..color = palette.marker,
        );
    }
    if (m.sentence case final sentence?) {
      fill.color = palette.marker.withValues(alpha: 0.22);
      for (final r in layout.boxesFor(b, sentence)) {
        canvas.drawRect(r, fill);
      }
      if (m.word case final word?) {
        fill.color = palette.marker;
        for (final r in layout.boxesFor(b, word)) {
          canvas.drawRect(Rect.fromLTRB(r.left, r.bottom - 3, r.right, r.bottom), fill);
        }
      }
    }
    b.painter!.paint(canvas, b.textOffset);
    if (focus < 0 || settings.dimming == 0) return;
    for (var i = b.firstLine; i < b.firstLine + b.lineCount; i++) {
      final a = veil((i - focus).abs(), settings.radius, settings.dimming);
      final v = layout.lines[i];
      final spoken = m.sentence != null && v.start < m.sentence!.end && v.end > m.sentence!.start;
      if (a == 0 || spoken) continue;
      canvas.drawRect(
        Rect.fromLTRB(0, v.top - b.top, size.width, v.bottom - b.top),
        fill..color = palette.background.withValues(alpha: a),
      );
    }
  }

  @override
  bool shouldRepaint(_BlockPainter old) =>
      old.layout != layout || old.index != index || old.palette != palette || old.settings != settings || old.marks != marks;
}
