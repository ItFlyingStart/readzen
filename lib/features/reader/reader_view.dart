import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/settings/focus_settings.dart';
import '../../core/settings/prefs.dart';
import '../../core/text/blocks.dart';
import '../../core/text/segmentation.dart';
import '../../core/theme/app_theme.dart';
import '../focus_lens/focus_lens.dart';
import 'chapter_layout.dart';
import 'reader_controller.dart';

/// The page: laid-out text, the focus lens around it, and its handle.
class ReaderView extends StatefulWidget {
  const ReaderView({
    super.key,
    required this.controller,
    required this.settings,
    required this.focus,
    required this.controlsShown,
    required this.imagePath,
    required this.onToggleControls,
    required this.onBlockMenu,
  });
  final ReaderController controller;
  final ReaderSettings settings;
  final FocusSettings focus;
  final bool controlsShown;
  final String Function(String name) imagePath;
  final VoidCallback onToggleControls;
  final void Function(TextBlock block, int offset) onBlockMenu;

  @override
  State<ReaderView> createState() => _ReaderViewState();
}

const _topPad = 24.0;

class _ReaderViewState extends State<ReaderView> with SingleTickerProviderStateMixin {
  ChapterLayout? _layout;
  OpenChapter? _chapter;
  ScrollController _scroll = ScrollController();
  double _viewport = 0;
  int _generation = 0;
  double _dragY = 0;
  late final _lens = LensPosition(this);

  /// The touch in progress stopped the moving lens and does nothing else.
  bool _touchPaused = false;

  /// The reader is placing the lens on text that is already in sight.
  bool _placing = false;

  void _place(int line) {
    _placing = true;
    c.select(line);
    _placing = false;
  }

  ReaderController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    c.reveal = _reveal;
    c.marks.addListener(_placeLens);
  }

  @override
  void didUpdateWidget(ReaderView old) {
    super.didUpdateWidget(old);
    if (old.focus.count != widget.focus.count) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _placeLens() : null);
  }

  /// Moves the painted lens to the marked line.
  void _placeLens({bool glide = true}) {
    final l = _layout;
    final at = c.marks.value.lens;
    if (l == null || at == null || l.lines.isEmpty) return _lens.moveTo(null, glide: false);
    final to = _span(l.lineAtOffset(at));
    final now = _lens.value;
    // Far jumps would sweep over the page.
    final near = now != null && (to.$1 - now.$1).abs() < _viewport / 2;
    _lens.moveTo(to, glide: glide && near && !context.reducedMotion);
  }

  /// Top and bottom of a lens starting at [line].
  (double, double) _span(int line) {
    final l = _layout!;
    return (l.lines[line].top, l.lines[lensEnd(l, line, widget.focus.count)].bottom);
  }

  @override
  void dispose() {
    c.reveal = null;
    c.marks.removeListener(_placeLens);
    _lens.dispose();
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
    final top = c.offset == 0 || line < 0 ? 0.0 : layout.lines[line].top + (widget.focus.on ? _topPad - _viewport * 0.35 : 0);
    final oldScroll = _scroll;
    _scroll = ScrollController(initialScrollOffset: math.max(0, math.min(top, layout.height)));
    _layout = layout;
    _chapter = chapter;
    _generation++;
    c.attach(layout);
    _lens.reset();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldScroll.dispose();
      old?.dispose();
      if (!mounted) return;
      _placeLens(glide: false);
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
    final v = _span(line);
    final y = v.$1 + _topPad - _offset;
    final height = v.$2 - v.$1;
    if (_placing && (c.holding || (y >= 0 && y + height <= _viewport))) return;
    if (y >= _viewport * 0.12 && y + height <= _viewport * 0.72) return;
    final p = _scroll.position;
    final target = (v.$1 + _topPad - _viewport * 0.3).clamp(p.minScrollExtent, p.maxScrollExtent);
    if ((target - _offset).abs() < 1) return;
    if (context.reducedMotion || (target - _offset).abs() > _viewport * 2) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOut);
    }
  }

  void _tap(Offset local) {
    if (_touchPaused) return;
    final l = _layout!;
    final point = local + Offset(0, _offset - _topPad);
    if (point.dy > l.height) return widget.onToggleControls();
    final link = l.linkAt(point);
    if (link != null) {
      final [chapter, offset] = link.split(':').map(int.parse).toList();
      c.goTo(chapter, offset);
      return;
    }
    // A tap always hides the controls first, so it never moves the lens by surprise.
    if (!c.lensOn || widget.controlsShown || l.lines.isEmpty) return widget.onToggleControls();
    final line = l.lineAtY(point.dy);
    final first = c.lensLine;
    line >= first && line <= lensEnd(l, first, widget.focus.count) ? widget.onToggleControls() : _place(line);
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
    final focus = widget.focus;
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
            c.holding = true;
            _touchPaused = c.autoAdvance && widget.focus.pauseOnTouch;
            if (_touchPaused) c.stopAuto();
          },
          onPointerUp: (_) => c.holding = false,
          onPointerCancel: (_) => c.holding = false,
          child: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n is ScrollUpdateNotification) _reportVisible();
                  if (n is ScrollStartNotification && n.dragDetails != null) {
                    // The reader is looking elsewhere; do not pull the page back.
                    c.stopAuto();
                    if (widget.controlsShown) widget.onToggleControls();
                  }
                  return false;
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (d) => _tap(d.localPosition),
                  onLongPressStart: (d) => _menuAt(d.localPosition),
                  child: CustomPaint(
                    painter: focus.on ? _lensPainter(layout, palette) : null,
                    foregroundPainter: focus.on ? _lensPainter(layout, palette, veil: true) : null,
                    child: ListView.builder(
                      key: ValueKey(_generation),
                      controller: _scroll,
                      padding: const EdgeInsets.only(top: _topPad),
                      itemCount: layout.blocks.length + 1,
                      itemExtentBuilder: (i, _) =>
                          i < layout.blocks.length ? layout.blocks[i].height : (i == layout.blocks.length ? footer : null),
                      itemBuilder: (context, i) => i == layout.blocks.length ? _footer(context) : _block(layout, i, palette),
                    ),
                  ),
                ),
              ),
              if (focus.on) _handle(palette),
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
      return ExcludeSemantics(
        child: Center(child: Container(width: 60, height: 1.5, color: palette.text.withValues(alpha: 0.4))),
      );
    }
    if (b.block.image case final image?) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        child: Image.file(
          File(widget.imagePath(image)),
          fit: BoxFit.contain,
          semanticLabel: b.block.alt.isEmpty ? null : b.block.alt,
          excludeFromSemantics: b.block.alt.isEmpty,
          errorBuilder: (_, _, _) => Center(
            child: Text(b.block.alt, style: TextStyle(color: palette.text)),
          ),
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
      child: CustomPaint(painter: _BlockPainter(layout, i, c.marks, palette), size: Size.infinite),
    );
  }

  LensPainter _lensPainter(ChapterLayout layout, ReaderPalette palette, {bool veil = false}) => LensPainter(
    position: _lens,
    repaint: Listenable.merge([_scroll, _lens, if (veil) c.marks]),
    top: () => _topPad - _offset,
    height: layout.height,
    margin: layout.typography.margin,
    focus: widget.focus,
    palette: palette,
    veil: veil,
    keepClear: () {
      final spoken = c.marks.value.sentence;
      if (spoken == null || layout.lines.isEmpty) return null;
      return (layout.lines[layout.lineAtOffset(spoken.start)].top, layout.lines[layout.lineAtOffset(spoken.end - 1)].bottom);
    },
  );

  Widget _handle(ReaderPalette palette) => ListenableBuilder(
    listenable: Listenable.merge([_scroll, _lens]),
    builder: (context, _) {
      final at = _lens.value;
      if (at == null) return const SizedBox.shrink();
      final shift = _topPad - _offset;
      if (at.$2 + shift < 0 || at.$1 + shift > _viewport || _viewport < 48) return const SizedBox.shrink();
      // Stays on the page, also when part of the lens is scrolled away.
      final y = ((at.$1 + at.$2) / 2 + shift).clamp(24.0, _viewport - 24);
      return Positioned(
        right: 0,
        top: y - 24,
        // Screen readers use the step buttons below the page instead.
        child: ExcludeSemantics(
          child: GestureDetector(
            key: const Key('lens-handle'),
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(Offset(_layout!.width - 48, y - 24) + d.localPosition),
            onVerticalDragStart: (_) => _dragY = y,
            onVerticalDragUpdate: (d) {
              final l = _layout!;
              _dragY = (_dragY + d.delta.dy).clamp(0, _viewport);
              final count = widget.focus.count;
              // The finger holds the middle of the lens.
              final to = l.lineAtY(_dragY + _offset - _topPad) - (count - 1) ~/ 2;
              final int last = math.max(0, l.lines.length - count);
              final line = to.clamp(0, last);
              if (line != c.lensLine) _place(line);
            },
            child: SizedBox.square(
              dimension: 48,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: 5,
                  height: 32,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(color: palette.marker, borderRadius: BorderRadius.circular(3)),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _BlockPainter extends CustomPainter {
  _BlockPainter(this.layout, this.index, this.marks, this.palette) : super(repaint: marks);
  final ChapterLayout layout;
  final int index;
  final ValueNotifier<ReaderMarks> marks;
  final ReaderPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final b = layout.blocks[index];
    final m = marks.value;
    final fill = Paint();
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
  }

  @override
  bool shouldRepaint(_BlockPainter old) => old.layout != layout || old.index != index || old.palette != palette || old.marks != marks;
}
