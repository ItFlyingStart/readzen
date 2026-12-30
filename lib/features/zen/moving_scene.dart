import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import 'retreats.dart';

/// One loop of a scene. Long enough that the repeat is not noticed.
const sceneLoop = Duration(seconds: 24);

/// A retreat whose water, mist, light or stars move softly.
///
/// It is the same still picture whenever moving is unwanted or impossible: with
/// reduced motion, when switched off, while loading and on errors.
class MovingScene extends ConsumerWidget {
  const MovingScene(this.retreat, {super.key, this.card = false, this.alignment = Alignment.center});
  final Retreat retreat;
  final bool card;
  final Alignment alignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final still = RetreatImage(card ? retreat.card : retreat.image, alignment: alignment);
    if (context.reducedMotion || !ref.watch(prefsProvider).sceneMotion) return still;
    return Stack(
      fit: StackFit.expand,
      children: [
        still,
        _Motion(retreat: retreat, card: card, alignment: alignment, key: ValueKey((retreat.id, card))),
      ],
    );
  }
}

class _Motion extends StatefulWidget {
  const _Motion({super.key, required this.retreat, required this.card, required this.alignment});
  final Retreat retreat;
  final bool card;
  final Alignment alignment;
  @override
  State<_Motion> createState() => _MotionState();
}

class _MotionState extends State<_Motion> with SingleTickerProviderStateMixin {
  // Shared by all scenes; starting later must not restart the loop.
  static final _clock = Stopwatch()..start();
  static Future<ui.FragmentProgram>? _program;

  final _phase = ValueNotifier(0.0);
  late final Ticker _ticker;
  Duration _shown = Duration.zero;
  ui.FragmentShader? _shader;
  ImageInfo? _picture, _mask;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loading) unawaited(_load());
  }

  Future<void> _load() async {
    _loading = true;
    try {
      final configuration = createLocalImageConfiguration(context);
      final parts = await Future.wait([
        _read(widget.card ? widget.retreat.card : widget.retreat.image, configuration),
        _read(widget.retreat.mask, configuration),
      ]);
      _picture = parts[0];
      _mask = parts[1];
      final program = await (_program ??= ui.FragmentProgram.fromAsset('shaders/scene.frag'));
      if (!mounted) return _drop();
      setState(() => _shader = program.fragmentShader());
      _ticker.start();
    } catch (_) {
      _program = null;
      _drop(); // the still picture below stays
    }
  }

  Future<ImageInfo> _read(String asset, ImageConfiguration configuration) {
    final done = Completer<ImageInfo>();
    final stream = AssetImage(asset).resolve(configuration);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (image, _) {
        stream.removeListener(listener);
        done.isCompleted ? image.dispose() : done.complete(image);
      },
      onError: (e, s) {
        stream.removeListener(listener);
        if (!done.isCompleted) done.completeError(e, s);
      },
    );
    stream.addListener(listener);
    return done.future;
  }

  /// Slow movement needs no more than 30 pictures per second.
  void _tick(Duration elapsed) {
    if (elapsed - _shown < const Duration(milliseconds: 32)) return;
    _shown = elapsed;
    _phase.value = _clock.elapsedMicroseconds % sceneLoop.inMicroseconds / sceneLoop.inMicroseconds;
  }

  void _drop() {
    _picture?.dispose();
    _mask?.dispose();
    _picture = _mask = null;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phase.dispose();
    _shader?.dispose();
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    if (shader == null) return const SizedBox.expand();
    return RepaintBoundary(
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.infinite,
          painter: ScenePainter(
            shader: shader,
            picture: _picture!.image,
            mask: _mask!.image,
            retreat: widget.retreat,
            card: widget.card,
            alignment: widget.alignment,
            phase: _phase,
          ),
        ),
      ),
    );
  }
}

/// Paints the scene as [BoxFit.cover] would, with its moving parts displaced.
class ScenePainter extends CustomPainter {
  ScenePainter({
    required this.shader,
    required this.picture,
    required this.mask,
    required this.retreat,
    required this.card,
    required this.alignment,
    required this.phase,
  }) : super(repaint: phase);
  final ui.FragmentShader shader;
  final ui.Image picture;
  final ui.Image mask;
  final Retreat retreat;
  final bool card;
  final Alignment alignment;
  final ValueListenable<double> phase;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final whole = Size(picture.width.toDouble(), picture.height.toDouble());
    final scale = math.max(size.width / whole.width, size.height / whole.height);
    final part = alignment.inscribe(size / scale, Offset.zero & whole);
    // Everything is measured in the portrait scene, so masks fit both pictures.
    final frame = card ? retreat.cardFrame : const Rect.fromLTWH(0, 0, 1, 1);
    final view = Rect.fromLTWH(
      frame.left + part.left / whole.width * frame.width,
      frame.top + part.top / whole.height * frame.height,
      part.width / whole.width * frame.width,
      part.height / whole.height * frame.height,
    );
    var i = 0;
    for (final v in [
      size.width, size.height, phase.value, //
      view.left, view.top, view.width, view.height,
      frame.left, frame.top, frame.width, frame.height,
      retreat.air.index.toDouble(), retreat.water.index.toDouble(),
    ]) {
      shader.setFloat(i++, v);
    }
    shader
      ..setImageSampler(0, picture, filterQuality: FilterQuality.medium)
      ..setImageSampler(1, mask, filterQuality: FilterQuality.low);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(ScenePainter old) => old.shader != shader || old.alignment != alignment;
}
