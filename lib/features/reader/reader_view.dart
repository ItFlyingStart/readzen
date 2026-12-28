import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database.dart' show Highlight;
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
    required this.onHighlight,
    required this.selectionBar,
    this.edgeTurns = true,
  });
  final ReaderController controller;
  final ReaderSettings settings;
  final FocusSettings focus;
  final bool controlsShown;
  final String Function(String name) imagePath;
  final VoidCallback onToggleControls;
  final void Function(TextBlock block, int offset) onBlockMenu;
  final void Function(Highlight highlight) onHighlight;

  /// Actions for the selected text.
  final Widget selectionBar;

  /// A tap near the left or right edge turns the page.
  final bool edgeTurns;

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

  /// The lens is taken along by scrolling, so it keeps to the edge of the page.
  bool _carrying = false;

  /// Counts the scrolling started by the app itself; zero when none is going on.
  int _ownScrolls = 0;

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
    c.turnPage = _turn;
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
    _lens.moveTo(to, glide: glide && !_carrying && near && !context.reducedMotion);
  }

  /// Top and bottom of a lens starting at [line].
  (double, double) _span(int line) {
    final l = _layout!;
    return (l.lines[line].top, l.lines[lensEnd(l, line, widget.focus.count)].bottom);
  }

  @override
  void dispose() {
    c.reveal = null;
    c.turnPage = null;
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
    _turnTo = null;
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

  void _reportVisible({bool scrolled = false}) {
    final l = _layout;
    if (l == null || l.lines.isEmpty || !_scroll.hasClients) return;
    final top = _offset - _topPad, bottom = top + _viewport;
    var first = l.lineAtY(top), last = l.lineAtY(bottom);
    if (l.lines[first].top < top - 1 && first < last) first++;
    if (l.lines[last].bottom > bottom + 1 && last > first) last--;
    final range = TextSpanRange(l.lines[first].start, l.lines[last].end);
    if (!c.lensOn) return c.onVisible(range);
    if (!scrolled || _ownScrolls > 0) return;
    _carrying = true;
    c.onScrolled(range, c.lensLine.clamp(first, math.max(first, last - widget.focus.count + 1)));
    _carrying = false;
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
    _ownScrolls++;
    if (context.reducedMotion || (target - _offset).abs() > _viewport * 2) {
      _scroll.jumpTo(target);
      _ownScrolls--;
    } else {
      // Also completes when a finger takes over.
      _scroll.animateTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOut).whenComplete(() => _ownScrolls--);
    }
  }

  /// Where a page being turned will end, so that quick taps add up.
  double? _turnTo;

  void _turn(int direction) {
    final l = _layout;
    if (l == null || !_scroll.hasClients) return;
    c.touch();
    c.stopAuto();
    c.selection.value = null;
    final p = _scroll.position;
    final now = _turnTo ?? _offset;
    final top = now - _topPad;
    final to = direction > 0 ? l.pageAfter(top, top + _viewport) : l.pageBefore(top, _viewport);
    if (to == null || (direction > 0 && now >= p.maxScrollExtent - 1)) {
      if (direction > 0 && c.hasNext) c.nextChapter();
      if (direction < 0 && c.chapter!.index > 0) c.goTo(c.chapter!.index - 1, 1 << 30);
      return;
    }
    final target = to <= 0 ? 0.0 : (to + _topPad).clamp(p.minScrollExtent, p.maxScrollExtent);
    if (context.reducedMotion) return _scroll.jumpTo(target);
    _turnTo = target;
    _scroll.animateTo(target, duration: const Duration(milliseconds: 220), curve: Curves.easeOut).whenComplete(() {
      // A quick second tap stops the movement, but still counts from its end.
      if (_turnTo == target && (_offset - target).abs() < 1) _turnTo = null;
    });
  }

  Offset _onPage(Offset local) => local + Offset(0, _offset - _topPad);

  TextSpanRange? _anchor;

  void _select(Offset local) {
    final word = _layout!.wordAt(_onPage(local));
    _anchor = word;
    if (word == null) return;
    c.stopAuto();
    if (widget.controlsShown) widget.onToggleControls();
    HapticFeedback.selectionClick();
    c.selection.value = word;
  }

  void _extend(Offset local) {
    final word = _layout!.wordAt(_onPage(local)), from = _anchor;
    if (word == null || from == null) return;
    c.selection.value = TextSpanRange(math.min(from.start, word.start), math.max(from.end, word.end));
  }

  void _tap(Offset local) {
    if (_touchPaused) return;
    if (c.selection.value != null) {
      c.selection.value = null;
      return;
    }
    final l = _layout!;
    final point = local + Offset(0, _offset - _topPad);
    final link = l.linkAt(point);
    if (link != null) {
      final [chapter, offset] = link.split(':').map(int.parse).toList();
      c.goTo(chapter, offset, remember: true);
      return;
    }
    final at = l.offsetAt(point);
    final marked = at == null
        ? null
        : c.highlights.value.where((h) => h.chapter == c.chapter!.index && at >= h.rangeStart && at < h.rangeEnd).firstOrNull;
    if (marked != null) {
      final b = l.blocks[l.blockAtY(point.dy)];
      final boxes = l.boxesFor(b, TextSpanRange(marked.rangeStart, marked.rangeEnd));
      if (boxes.any((r) => r.inflate(4).contains(point - Offset(0, b.top)))) return widget.onHighlight(marked);
    }
    if (widget.edgeTurns && !widget.controlsShown) {
      final edge = l.width * 0.18;
      final forward = isRtl(l.text) ? -1 : 1;
      if (local.dx < edge) return _turn(-forward);
      if (local.dx > l.width - edge) return _turn(forward);
    }
    if (point.dy > l.height) return widget.onToggleControls();
    // A tap always hides the controls first, so it never moves the lens by surprise.
    if (!c.lensOn || widget.controlsShown || l.lines.isEmpty) return widget.onToggleControls();
    final line = l.lineAtY(point.dy);
    final first = c.lensLine;
    line >= first && line <= lensEnd(l, first, widget.focus.count) ? widget.onToggleControls() : _place(line);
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
            c.found.value = null;
            _touchPaused = c.autoAdvance && widget.focus.pauseOnTouch;
            if (_touchPaused) c.stopAuto();
          },
          onPointerUp: (_) => c.holding = false,
          onPointerCancel: (_) => c.holding = false,
          child: Stack(
            children: [
              NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n is ScrollUpdateNotification) _reportVisible(scrolled: true);
                  if (n is ScrollStartNotification && n.dragDetails != null) {
                    // The reader is looking elsewhere; do not pull the page back.
                    c.stopAuto();
                    _turnTo = null;
                    if (widget.controlsShown) widget.onToggleControls();
                  }
                  return false;
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (d) => _tap(d.localPosition),
                  onLongPressStart: (d) => _select(d.localPosition),
                  onLongPressMoveUpdate: (d) => _extend(d.localPosition),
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
              Positioned.fill(child: _selection(palette)),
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
      child: CustomPaint(painter: _BlockPainter(layout, i, c, palette), size: Size.infinite),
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

  /// Handles at both ends of the selected text, and what can be done with it.
  Widget _selection(ReaderPalette palette) => ListenableBuilder(
    listenable: Listenable.merge([c.selection, _scroll]),
    builder: (context, _) {
      final range = c.selection.value, l = _layout;
      if (range == null || l == null) return const SizedBox.shrink();
      final first = l.edgeOf(range, end: false), last = l.edgeOf(range, end: true);
      if (first == null || last == null) return const SizedBox.shrink();
      final shift = _topPad - _offset;
      final low = last.bottom + shift > _viewport - 130;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          _grip(palette, first.bottomLeft + Offset(0, shift), (o) => _dragEdge(o, start: true), const Key('selection-start')),
          _grip(palette, last.bottomRight + Offset(0, shift), (o) => _dragEdge(o, start: false), const Key('selection-end')),
          Positioned(left: 8, right: 8, top: low ? 8 : null, bottom: low ? null : 8, child: widget.selectionBar),
        ],
      );
    },
  );

  void _dragEdge(Offset point, {required bool start}) {
    final now = c.selection.value, word = _layout!.wordAt(_onPage(point));
    if (now == null || word == null) return;
    if (start) {
      if (word.start < now.end) c.selection.value = TextSpanRange(word.start, now.end);
    } else if (word.end > now.start) {
      c.selection.value = TextSpanRange(now.start, word.end);
    }
  }

  Offset _gripAt = Offset.zero;

  Widget _grip(ReaderPalette palette, Offset at, void Function(Offset) onDrag, Key key) => Positioned(
    left: at.dx - 24,
    top: at.dy - 14,
    child: ExcludeSemantics(
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        // The finger is below the text it points at.
        onPanStart: (_) => _gripAt = at - const Offset(0, 10),
        onPanUpdate: (d) => onDrag(_gripAt += d.delta),
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(color: palette.marker, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    ),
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
            onTapUp: (d) => _tap(Offset(_layout!.width / 2, y - 24 + d.localPosition.dy)),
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
  _BlockPainter(this.layout, this.index, this.c, this.palette)
    : marks = c.marks,
      super(repaint: Listenable.merge([c.marks, c.selection, c.found, c.highlights]));
  final ReaderController c;
  final ChapterLayout layout;
  final int index;
  final ValueNotifier<ReaderMarks> marks;
  final ReaderPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final b = layout.blocks[index];
    final m = marks.value;
    final fill = Paint();
    void wash(TextSpanRange range, Color color) {
      fill.color = color;
      for (final r in layout.boxesFor(b, range)) {
        canvas.drawRect(r, fill);
      }
    }

    for (final h in c.highlights.value) {
      if (h.chapter == c.chapter?.index) wash(TextSpanRange(h.rangeStart, h.rangeEnd), palette.note);
    }
    if (c.found.value case final found?) wash(found, palette.note);
    if (c.selection.value case final selected?) wash(selected, palette.marker.withValues(alpha: 0.35));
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
