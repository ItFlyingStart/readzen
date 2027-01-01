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

  /// Given the selected text and the height there is for its meaning.
  final Widget Function(TextSpanRange selected, double room) selectionBar;

  /// A tap near the left or right edge turns the page.
  final bool edgeTurns;

  @override
  State<ReaderView> createState() => ReaderViewState();
}

/// Room above and below the text.
const pagePadding = 12.0;

/// A laid-out chapter and the pages it takes on this screen.
class _Paged {
  _Paged(this.chapter, this.layout);

  /// Number of the chapter in the book.
  final int chapter;
  final ChapterLayout layout;
  double _height = -1;
  List<(double, double)> pages = const [];

  void fit(double height) {
    if (height == _height) return;
    _height = height;
    pages = layout.pages(height);
  }

  int pageAt(double y) => math.max(0, pages.lastIndexWhere((p) => p.$1 <= y + 0.5));

  (int, int)? lines(int page) => layout.linesBetween(pages[page].$1, pages[page].$2);

  TextSpanRange? text(int page) {
    final l = lines(page);
    return l == null ? null : TextSpanRange(layout.lines[l.$1].start, layout.lines[l.$2].end);
  }

  /// Offset at which a page starts.
  int start(int page) => text(page)?.start ?? layout.blocks[layout.blockAtY(pages[page].$1 + 1)].block.start;
}

/// Turns the page after a slow drag over a fifth of it; normally that takes half.
class _TurnPhysics extends PageScrollPhysics {
  const _TurnPhysics(this.from, {super.parent});

  /// The page that is being turned.
  final int Function() from;

  @override
  _TurnPhysics applyTo(ScrollPhysics? ancestor) => _TurnPhysics(from, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final tolerance = toleranceFor(position);
    final moved = position.pixels / position.viewportDimension - from();
    final fling = velocity.abs() > tolerance.velocity;
    if (fling || position.outOfRange || moved.abs() < 0.2 || moved.abs() > 1) return super.createBallisticSimulation(position, velocity);
    final to = (from() + moved.sign) * position.viewportDimension;
    if ((to - position.pixels).abs() < tolerance.distance) return null; // it is there
    return ScrollSpringSimulation(spring, position.pixels, to, velocity, tolerance: tolerance);
  }
}

class ReaderViewState extends State<ReaderView> with SingleTickerProviderStateMixin {
  final _ready = <OpenChapter, _Paged>{};
  (double, ReaderTypography, double)? _metrics;
  _Paged? _paged;
  OpenChapter? _chapter;
  PageController _pager = PageController();
  double _viewport = 0;
  double _shownHeight = 0;
  int _generation = 0;
  double _dragY = 0;
  late final _lens = LensPosition(this);

  /// Page of the chapter being read; one before or after it while another
  /// chapter opens, or at the end of the book.
  int _page = 0;

  /// Where a page being turned will end, so that quick taps add up.
  int? _target;
  final _turning = Stopwatch()..start();

  /// The app itself turns the page, to follow the lens or speech.
  bool _following = false;

  /// The touch in progress stopped the moving lens and does nothing else.
  bool _touchPaused = false;

  ReaderController get c => widget.controller;
  ChapterLayout get _layout => _paged!.layout;

  int get page => _page;
  List<(double, double)> get pages => _paged!.pages;

  /// The chapter before this one ends on the page before the first.
  int get _lead => c.chapter!.index > 0 ? 1 : 0;

  (double, double)? get _slice => _paged != null && _page >= 0 && _page < pages.length ? pages[_page] : null;

  @override
  void initState() {
    super.initState();
    c.reveal = _reveal;
    c.turnPage = _turn;
    c.marks.addListener(_placeLens);
  }

  @override
  void didUpdateWidget(ReaderView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focus.count != widget.focus.count) WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _placeLens() : null);
  }

  /// Moves the painted lens to the marked line.
  void _placeLens({bool glide = true}) {
    final at = c.marks.value.lens;
    if (_paged == null || at == null || _layout.lines.isEmpty) return _lens.moveTo(null, glide: false);
    final to = _span(_layout, _layout.lineAtOffset(at));
    final now = _lens.value;
    final samePage = now != null && _paged!.pageAt(now.$1) == _paged!.pageAt(to.$1);
    _lens.moveTo(to, glide: glide && samePage && !context.reducedMotion);
  }

  /// Top and bottom of a lens starting at [line].
  (double, double) _span(ChapterLayout l, int line) => (l.lines[line].top, l.lines[lensEnd(l, line, widget.focus.count)].bottom);

  @override
  void dispose() {
    c.reveal = null;
    c.turnPage = null;
    c.marks.removeListener(_placeLens);
    _lens.dispose();
    _pager.dispose();
    for (final p in _ready.values) {
      p.layout.dispose();
    }
    super.dispose();
  }

  double get _textHeight => math.max(40, _viewport - 2 * pagePadding);

  _Paged _fit(OpenChapter chapter) {
    final (width, typography, image) = _metrics!;
    return _ready[chapter] ??= _Paged(
      chapter.index,
      ChapterLayout(text: chapter.text, source: chapter.blocks, width: width, typography: typography, imageHeight: image),
    )..fit(_textHeight);
  }

  void _ensurePages(double width, ReaderTypography typography) {
    final chapter = c.chapter!;
    final metrics = (width, typography, math.min(260.0, _textHeight));
    final unused = <ChapterLayout>[];
    if (metrics != _metrics) {
      _metrics = metrics;
      unused.addAll([for (final p in _ready.values) p.layout]);
      _ready.clear();
    }
    final paged = _fit(chapter)..fit(_textHeight);
    if (identical(paged, _paged) && identical(c.layout, paged.layout) && _shownHeight == _textHeight) return;
    final attach = !identical(c.layout, paged.layout);
    _paged = paged;
    _chapter = chapter;
    _shownHeight = _textHeight;
    _page = paged.layout.blocks.isEmpty ? 0 : paged.pageAt(paged.layout.topOf(c.offset));
    _target = null;
    _following = false;
    _generation++;
    final old = _pager;
    _pager = PageController(initialPage: _page + _lead);
    if (attach) {
      c.attach(paged.layout);
      _lens.reset();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      old.dispose();
      _ready.removeWhere((chapter, p) {
        if (identical(chapter, _chapter) || identical(c.near(chapter.index), chapter)) return false;
        unused.add(p.layout);
        return true;
      });
      for (final l in unused) {
        l.dispose();
      }
      if (!mounted) return;
      _placeLens(glide: false);
      if (_slice != null && _paged!.text(_page) != null) c.onShown(_paged!.text(_page)!);
      if (attach) c.layoutChanged();
    });
  }

  /// The page came to rest. If it is another one, the reader turned to it.
  void _settle() {
    if (!_pager.hasClients) return;
    final at = _pager.page!, to = at.round() - _lead;
    if ((at - at.round()).abs() > 0.01) return;
    // A touch right after a tap can stop the movement before it has begun.
    if (to == _page && _target != null && _target != at.round() && _turning.elapsedMilliseconds < 500) return;
    _target = null;
    _following = false;
    if (to == _page) return;
    final left = _slice == null ? null : _paged!.text(_page);
    _page = to;
    if (to < 0) {
      final previous = c.near(c.chapter!.index - 1);
      final paged = previous == null ? null : _fit(previous);
      c.goTo(c.chapter!.index - 1, paged?.start(paged.pages.length - 1) ?? 1 << 30);
    } else if (to >= pages.length) {
      c.nextChapter(page: left);
    } else {
      c.onTurned(left, _paged!.text(to), _paged!.start(to));
    }
  }

  void _turn(int direction) {
    if (!_pager.hasClients) return;
    c.touch();
    c.stopAuto();
    c.selection.value = null;
    final now = (_turning.elapsedMilliseconds < 500 ? _target : null) ?? _page + _lead;
    final to = (now + direction).clamp(0, _lead + pages.length);
    if (to != now) _goTo(to);
  }

  void _goTo(int to, {bool animate = true}) {
    _target = to;
    _turning.reset();
    // Both end in [_settle]. A touch may stop the movement halfway, but a quick
    // second tap still counts from where it was going.
    if (!animate || context.reducedMotion) return _pager.jumpToPage(to);
    _pager.animateToPage(to, duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
  }

  void _reveal(int line) {
    if (_paged == null || !_pager.hasClients) return;
    final to = _paged!.pageAt(_layout.lines[line].top);
    if (to == _page) return;
    final near = (to - _page).abs() == 1;
    _page = to;
    _following = true;
    _goTo(to + _lead, animate: near);
  }

  /// A point on the screen in chapter coordinates, kept within the page.
  Offset _onPage(Offset local) {
    final (top, bottom) = _slice!;
    return Offset(local.dx, (local.dy - pagePadding + top).clamp(top, bottom - 1));
  }

  TextSpanRange? _anchor;

  void _select(Offset local) {
    final word = _slice == null ? null : _layout.wordAt(_onPage(local));
    _anchor = word;
    if (word == null) return;
    c.stopAuto();
    if (widget.controlsShown) widget.onToggleControls();
    HapticFeedback.selectionClick();
    c.selection.value = word;
  }

  void _extend(Offset local) {
    if (_slice == null) return;
    final word = _layout.wordAt(_onPage(local)), from = _anchor;
    if (word == null || from == null) return;
    c.selection.value = TextSpanRange(math.min(from.start, word.start), math.max(from.end, word.end));
  }

  void _tap(Offset local) {
    if (_touchPaused) return;
    if (c.selection.value != null) {
      c.selection.value = null;
      return;
    }
    final l = _layout, slice = _slice;
    final onText = slice != null && local.dy >= pagePadding && local.dy <= pagePadding + slice.$2 - slice.$1;
    if (onText) {
      final point = _onPage(local);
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
    }
    if (widget.edgeTurns && !widget.controlsShown) {
      final edge = l.width * 0.18;
      final forward = isRtl(l.text) ? -1 : 1;
      if (local.dx < edge) return _turn(-forward);
      if (local.dx > l.width - edge) return _turn(forward);
    }
    // A tap always hides the controls first, so it never moves the lens by surprise.
    if (!onText || !c.lensOn || widget.controlsShown || l.lines.isEmpty) return widget.onToggleControls();
    final line = l.lineAtY(_onPage(local).dy);
    final first = c.lensLine;
    line >= first && line <= lensEnd(l, first, widget.focus.count) ? widget.onToggleControls() : c.select(line);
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
        _ensurePages(box.maxWidth, typography);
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
                  if (n is ScrollStartNotification && n.dragDetails != null) {
                    c.stopAuto();
                    c.selection.value = null;
                    _target = null;
                    _following = false;
                    if (widget.controlsShown) widget.onToggleControls();
                  }
                  if (n is ScrollEndNotification) _settle();
                  return false;
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: (d) => _tap(d.localPosition),
                  onLongPressStart: (d) => _select(d.localPosition),
                  onLongPressMoveUpdate: (d) => _extend(d.localPosition),
                  child: PageView.builder(
                    key: ValueKey(_generation),
                    controller: _pager,
                    pageSnapping: false, // done by the physics
                    physics: _TurnPhysics(() => _page + _lead),
                    reverse: isRtl(_layout.text),
                    itemCount: _lead + pages.length + 1,
                    itemBuilder: (context, i) => _pageAt(context, i - _lead, palette),
                  ),
                ),
              ),
              Positioned.fill(child: _selection(palette)),
            ],
          ),
        );
      },
    );
  }

  /// Page [i] of this chapter, or the page next to it in another chapter.
  Widget _pageAt(BuildContext context, int i, ReaderPalette palette) {
    if (i >= 0 && i < pages.length) return _sheet(_paged!, i, palette);
    if (i > 0 && !c.hasNext) return _bookEnd(context, palette);
    final chapter = c.near(c.chapter!.index + (i < 0 ? -1 : 1));
    if (chapter == null) return const SizedBox.expand();
    final paged = _fit(chapter)..fit(_textHeight);
    return _sheet(paged, i < 0 ? paged.pages.length - 1 : 0, palette);
  }

  Widget _bookEnd(BuildContext context, ReaderPalette palette) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        spacing: 16,
        children: [
          Icon(Icons.task_alt, size: 40, color: palette.marker),
          Text(
            context.l.bookFinished,
            textAlign: TextAlign.center,
            style: context.type.titleLarge?.copyWith(color: palette.text),
          ),
        ],
      ),
    ),
  );

  Widget _sheet(_Paged paged, int i, ReaderPalette palette) {
    final layout = paged.layout;
    final (top, bottom) = paged.pages[i];
    // A page that is not open yet already shows the lens where it will be.
    (double, double)? lens() {
      if (identical(paged, _paged) && (i == _page || _following)) return _lens.value;
      final lines = c.lensOn ? paged.lines(i) : null;
      return lines == null ? null : _span(layout, lines.$1);
    }

    LensPainter painter({bool veil = false}) => LensPainter(
      position: lens,
      repaint: Listenable.merge([_lens, if (veil) c.marks]),
      top: pagePadding - top,
      page: (top, bottom),
      margin: layout.typography.margin,
      focus: widget.focus,
      palette: palette,
      veil: veil,
      keepClear: () {
        final spoken = c.marks.value.sentence;
        if (spoken == null || layout.lines.isEmpty || !identical(paged, _paged)) return null;
        return (layout.lines[layout.lineAtOffset(spoken.start)].top, layout.lines[layout.lineAtOffset(spoken.end - 1)].bottom);
      },
    );
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: widget.focus.on ? painter() : null,
            foregroundPainter: widget.focus.on ? painter(veil: true) : null,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: pagePadding,
                  height: bottom - top,
                  child: ClipRect(
                    child: Stack(
                      children: [
                        for (var n = 0; n < layout.blocks.length; n++)
                          if (layout.blocks[n].top + layout.blocks[n].height > top && layout.blocks[n].top < bottom)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: layout.blocks[n].top - top,
                              height: layout.blocks[n].height,
                              child: _block(paged, n, i, palette),
                            ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.focus.on && identical(paged, _paged)) _handle(palette, i),
      ],
    );
  }

  Widget _block(_Paged paged, int i, int page, ReaderPalette palette) {
    final layout = paged.layout;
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
    // Only what is on this page of a paragraph that goes on over the edge.
    final on = paged.lines(page);
    if (on == null || b.firstLine > on.$2 || b.firstLine + b.lineCount <= on.$1) return const SizedBox.shrink();
    final first = math.max(b.firstLine, on.$1), last = math.min(b.firstLine + b.lineCount - 1, on.$2);
    return Semantics(
      container: true,
      header: b.block.type == BlockType.heading,
      label: layout.text.substring(layout.lines[first].start, layout.lines[last].end),
      textDirection: b.painter!.textDirection,
      onTap: () => c.select(first),
      onLongPress: () => widget.onBlockMenu(b.block, layout.lines[first].start),
      onLongPressHint: context.l.paragraphOptions,
      child: CustomPaint(painter: _BlockPainter(layout, i, c, paged.chapter, palette), size: Size.infinite),
    );
  }

  /// Handles at both ends of the selected text, and what can be done with it.
  Widget _selection(ReaderPalette palette) => ListenableBuilder(
    listenable: c.selection,
    builder: (context, _) {
      final range = c.selection.value, l = _layout, slice = _slice;
      if (range == null || slice == null) return const SizedBox.shrink();
      final first = l.edgeOf(range, end: false), last = l.edgeOf(range, end: true);
      if (first == null || last == null) return const SizedBox.shrink();
      final shift = pagePadding - slice.$1;
      // Half of the page for the bar and the meaning, so that the word stays in sight.
      final room = math.min(300.0, (_viewport - 60) / 2 - 90);
      final meaning = room >= 90 && range.end - range.start <= 50 ? room : 0.0;
      final low = last.bottom + shift > _viewport - 130 - meaning;
      return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          _grip(palette, first.bottomLeft + Offset(0, shift), (o) => _dragEdge(o, start: true), const Key('selection-start')),
          _grip(palette, last.bottomRight + Offset(0, shift), (o) => _dragEdge(o, start: false), const Key('selection-end')),
          Positioned(left: 8, right: 8, top: low ? 8 : null, bottom: low ? null : 8, child: widget.selectionBar(range, meaning)),
        ],
      );
    },
  );

  void _dragEdge(Offset point, {required bool start}) {
    if (_slice == null) return;
    final now = c.selection.value, word = _layout.wordAt(_onPage(point));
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

  void _dragLens(double y) {
    final on = _slice == null ? null : _paged!.lines(_page);
    if (on == null) return;
    final count = widget.focus.count;
    // The finger holds the middle of the lens, which stays on the page.
    final to = _layout.lineAtY(_onPage(Offset(0, y)).dy) - (count - 1) ~/ 2;
    final int last = math.max(on.$1, on.$2 - count + 1);
    final line = to.clamp(on.$1, last);
    if (line != c.lensLine) c.select(line);
  }

  Widget _handle(ReaderPalette palette, int page) => ListenableBuilder(
    listenable: _lens,
    builder: (context, _) {
      final at = _lens.value;
      final (top, bottom) = pages[page];
      if (at == null || at.$2 <= top + 1 || at.$1 >= bottom - 1 || _viewport < 48) return const SizedBox.shrink();
      final y = ((math.max(at.$1, top) + math.min(at.$2, bottom)) / 2 + pagePadding - top).clamp(24.0, _viewport - 24);
      return Positioned(
        right: 0,
        top: y - 24,
        // Screen readers use the step buttons below the page instead.
        child: ExcludeSemantics(
          child: GestureDetector(
            key: const Key('lens-handle'),
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(Offset(_layout.width / 2, y - 24 + d.localPosition.dy)),
            onVerticalDragStart: (_) => _dragY = y,
            onVerticalDragUpdate: (d) => _dragLens(_dragY += d.delta.dy),
            // Holding it first is fine too, and does not select the text below.
            onLongPressStart: (_) => _dragY = y,
            onLongPressMoveUpdate: (d) => _dragLens(_dragY + d.offsetFromOrigin.dy),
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
  _BlockPainter(this.layout, this.index, this.c, this.chapter, this.palette)
    : marks = c.marks,
      skimming = c.skimming,
      super(repaint: Listenable.merge([c.marks, c.selection, c.found, c.highlights]));
  final ReaderController c;

  /// May be the one next to the open chapter, seen while turning to it.
  final int chapter;
  final ChapterLayout layout;
  final int index;
  final ValueNotifier<ReaderMarks> marks;
  final ReaderPalette palette;
  final bool skimming;

  @override
  void paint(Canvas canvas, Size size) {
    _paintText(canvas);
    final b = layout.blocks[index];
    final rest = skimming ? c.near(chapter)?.skipped[b.block.start] : null;
    if (rest == null) return;
    // One path, so that lines that touch are not dimmed twice.
    final veil = Path();
    for (final r in layout.boxesFor(b, rest)) {
      veil.addRect(r);
    }
    canvas.drawPath(veil, Paint()..color = palette.background.withValues(alpha: palette.dimLimit));
  }

  void _paintText(Canvas canvas) {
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
      if (h.chapter == chapter) wash(TextSpanRange(h.rangeStart, h.rangeEnd), palette.note);
    }
    if (chapter != c.chapter?.index) return b.painter!.paint(canvas, b.textOffset);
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
  bool shouldRepaint(_BlockPainter old) =>
      old.layout != layout || old.index != index || old.palette != palette || old.marks != marks || old.skimming != skimming;
}
