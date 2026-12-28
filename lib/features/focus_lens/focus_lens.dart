import 'dart:math' as math;
import 'dart:ui' show ClipOp;

import 'package:material_ui/material_ui.dart';

import '../../core/settings/focus_settings.dart';
import '../../core/theme/app_theme.dart';
import '../reader/chapter_layout.dart';

/// Last line of a lens that starts at [line] and shows up to [count] lines.
/// It stops at pictures and separators, which would make it very tall.
int lensEnd(ChapterLayout layout, int line, int count) {
  final lines = layout.lines;
  var last = line;
  while (last + 1 < lines.length && last + 1 < line + count && lines[last + 1].block - lines[last].block <= 1) {
    last++;
  }
  return last;
}

/// Where the lens is, in chapter coordinates. Glides between places.
class LensPosition extends ChangeNotifier {
  LensPosition(TickerProvider vsync) : _glide = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 200)) {
    _glide.addListener(notifyListeners);
  }
  final AnimationController _glide;
  (double, double)? _from, _to;

  /// Top and bottom, or null without a lens.
  (double, double)? get value {
    final from = _from, to = _to;
    if (to == null || from == null) return to;
    final t = Curves.easeOut.transform(_glide.value);
    return (from.$1 + (to.$1 - from.$1) * t, from.$2 + (to.$2 - from.$2) * t);
  }

  void moveTo((double, double)? to, {required bool glide}) {
    if (to == _to) return;
    final now = value;
    _from = glide ? now : null;
    _to = to;
    if (glide && now != null && to != null) {
      _glide.forward(from: 0);
    } else {
      _glide.stop();
      notifyListeners();
    }
  }

  /// Forgets the place without repainting, because line positions changed.
  void reset() {
    _glide.stop();
    _from = _to = null;
  }

  @override
  void dispose() {
    _glide.dispose();
    super.dispose();
  }
}

/// Paints the lens behind the text, or with [veil] the dimming over the text.
/// Painting never moves text and never receives touches.
class LensPainter extends CustomPainter {
  LensPainter({
    required this.position,
    required Listenable repaint,
    required this.top,
    required this.page,
    required this.margin,
    required this.focus,
    required this.palette,
    this.veil = false,
    this.keepClear,
  }) : super(repaint: repaint);

  /// Top and bottom of the lens in the chapter, or null without one.
  final (double, double)? Function() position;

  /// Screen position of the top of the chapter.
  final double top;

  /// The part of the chapter that is on this page.
  final (double, double) page;
  final double margin;
  final FocusSettings focus;
  final ReaderPalette palette;
  final bool veil;

  /// Lines that must not be dimmed, such as the sentence being spoken.
  final (double, double)? Function()? keepClear;

  static const _edge = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final lens = position();
    if (lens == null || lens.$2 <= page.$1 + 1 || lens.$1 >= page.$2 - 1) return;
    // A lens over the end of the page goes on at the next one.
    final at = (math.max(lens.$1, page.$1), math.min(lens.$2, page.$2));
    final y = top;
    canvas.clipRect(Offset.zero & size);
    if (veil) return _paintVeil(canvas, size, y, at);
    if (focus.mode == FocusMode.ruler) {
      canvas.drawRRect(
        RRect.fromLTRBR(margin - 6, y + at.$2 - 2, size.width - margin + 6, y + at.$2, const Radius.circular(1)),
        Paint()..color = palette.marker,
      );
      return;
    }
    final rect = Rect.fromLTRB(margin - 10, y + at.$1 - _edge, size.width - margin + 10, y + at.$2 + _edge);
    final clear = palette.highlight.withValues(alpha: 0);
    final fade = _edge / rect.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(12)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [clear, palette.highlight, palette.highlight, clear],
          stops: [0, fade, 1 - fade, 1],
        ).createShader(rect),
    );
  }

  void _paintVeil(Canvas canvas, Size size, double y, (double, double) at) {
    final strength = focus.dimming > palette.dimLimit ? palette.dimLimit : focus.dimming;
    if (strength == 0 || focus.mode == FocusMode.ruler) return;
    canvas.clipRect(Rect.fromLTRB(0, y + page.$1, size.width, y + page.$2));
    for (final r in [at, ?keepClear?.call()]) {
      canvas.clipRect(Rect.fromLTRB(0, y + r.$1, size.width, y + r.$2), clipOp: ClipOp.difference);
    }
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.background.withValues(alpha: strength));
  }

  @override
  bool shouldRepaint(LensPainter old) => true;
}
