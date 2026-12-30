import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readzen/core/providers.dart';
import 'package:readzen/features/zen/moving_scene.dart';
import 'package:readzen/features/zen/retreats.dart';

import '../harness.dart';

/// Set SCENES to a folder to also save pictures of the loops.
final _folder = Platform.environment['SCENES'];

Future<ui.Image> _image(String asset) async {
  final data = await rootBundle.load(asset);
  return (await (await ui.instantiateImageCodec(data.buffer.asUint8List())).getNextFrame()).image;
}

void main() {
  test('every scene moves softly, repeats without a jump and keeps still parts still', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final program = await ui.FragmentProgram.fromAsset('shaders/scene.frag');
    for (final r in Retreat.all) {
      final mask = await _image(r.mask);
      for (final card in [false, true]) {
        final picture = await _image(card ? r.card : r.image);
        final size = card ? const Size(200, 150) : const Size(180, 320);
        Future<Uint8List> frame(double phase, {bool moving = true}) async {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          if (moving) {
            ScenePainter(
              shader: program.fragmentShader(),
              picture: picture,
              mask: mask,
              retreat: r,
              card: card,
              alignment: Alignment.center,
              phase: ValueNotifier(phase),
            ).paint(canvas, size);
          } else {
            paintImage(canvas: canvas, rect: Offset.zero & size, image: picture, fit: BoxFit.cover, filterQuality: FilterQuality.medium);
          }
          final image = await recorder.endRecording().toImage(size.width.round(), size.height.round());
          if (_folder != null && moving) {
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            await File('$_folder/${r.id}${card ? '_card' : ''}_${(phase * 100).round()}.png').writeAsBytes(png!.buffer.asUint8List());
          }
          return (await image.toByteData())!.buffer.asUint8List();
        }

        double apart(Uint8List a, Uint8List b) {
          var sum = 0;
          for (var i = 0; i < a.length; i++) {
            sum += (a[i] - b[i]).abs();
          }
          return sum / a.length;
        }

        final start = await frame(0), later = await frame(0.31), next = await frame(0.0014), end = await frame(0.9999);
        final still = await frame(0, moving: false);
        final name = '${r.id} card: $card';
        expect(apart(start, later), inExclusiveRange(0.05, 8), reason: name); // moves
        expect(apart(start, still), lessThan(8), reason: name); // and stays the same scene
        expect(apart(start, end), lessThan(0.6), reason: name); // joins up
        expect(apart(start, next), lessThan(2), reason: name); // no flashing between two frames
      }
    }
  });

  test('stars twinkle, but the glow above the horizon does not break up', () async {
    final program = await ui.FragmentProgram.fromAsset('shaders/scene.frag');
    final r = Retreat.of('observatory')!;
    final picture = await _image(r.image), mask = await _image(r.mask);
    Future<Uint8List> frame(double phase) async {
      final recorder = ui.PictureRecorder();
      ScenePainter(
        shader: program.fragmentShader(),
        picture: picture,
        mask: mask,
        retreat: r,
        card: false,
        alignment: Alignment.center,
        phase: ValueNotifier(phase),
      ).paint(Canvas(recorder), const Size(360, 640));
      final image = await recorder.endRecording().toImage(360, 640);
      return (await image.toByteData())!.buffer.asUint8List();
    }

    // Share of pixels that change between two moments, from row [top] to [bottom].
    final a = await frame(0.1), b = await frame(0.45);
    double changed(int top, int bottom) {
      var n = 0;
      for (var i = top * 360 * 4; i < bottom * 360 * 4; i += 4) {
        if ((a[i + 1] - b[i + 1]).abs() > 6) n++;
      }
      return n / ((bottom - top) * 360);
    }

    expect(changed(0, 180), inExclusiveRange(0.0005, 0.06));
    expect(changed(190, 250), lessThan(0.05));
  });

  test('the waterfall falls along its curve, and faster further down', () async {
    final program = await ui.FragmentProgram.fromAsset('shaders/scene.frag');
    final r = Retreat.of('waterfall')!;
    final picture = await _image(r.image), mask = await _image(r.mask);
    Future<Uint8List> frame(double seconds) async {
      final recorder = ui.PictureRecorder();
      ScenePainter(
        shader: program.fragmentShader(),
        picture: picture,
        mask: mask,
        retreat: r,
        card: false,
        alignment: Alignment.center,
        phase: ValueNotifier(seconds / sceneLoop.inSeconds),
      ).paint(Canvas(recorder), const Size(360, 640));
      final image = await recorder.endRecording().toImage(360, 640);
      return (await image.toByteData())!.buffer.asUint8List();
    }

    // What changes against the average is the moving water, without the photo.
    final frames = [for (var i = 0; i < 24; i++) await frame(i * 0.1)];
    double water(int f, double x, double y) {
      final at = (y.round() * 360 + x.round()) * 4 + 1;
      return frames[f][at] - frames.fold(0, (a, b) => a + b[at]) / frames.length;
    }

    // Middle of the main stream at a height; the same line as in the shader.
    double middle(double y) => 360 * (0.465 + 0.24 * math.sqrt(y / 640 - 0.09));

    /// How far down, in pixels, the water at [y] is a tenth of a second later.
    int fallen(int y) {
      var best = 0;
      var least = double.infinity;
      for (var d = -40; d <= 40; d++) {
        var apart = 0.0;
        for (var f = 0; f + 1 < frames.length; f++) {
          for (var dx = -20; dx <= 20; dx += 2) {
            for (var dy = -8; dy <= 8; dy += 4) {
              final a = (y + dy).toDouble(), b = a + d;
              apart += math.pow(water(f, middle(a) + dx, a) - water(f + 1, middle(b) + dx, b), 2);
            }
          }
        }
        if (apart < least) (least, best) = (apart, d);
      }
      return best;
    }

    final high = fallen(130), low = fallen(260);
    expect(high, inInclusiveRange(8, 24));
    expect(low, inInclusiveRange(high + 3, 38));
  });

  test('waves come towards the viewer, and the sea runs up the beach and back', () async {
    final program = await ui.FragmentProgram.fromAsset('shaders/scene.frag');
    Future<List<Uint8List>> film(Retreat r, ui.Image picture, int count, double step) async {
      final mask = await _image(r.mask);
      return [
        for (var i = 0; i < count; i++)
          await () async {
            final recorder = ui.PictureRecorder();
            ScenePainter(
              shader: program.fragmentShader(),
              picture: picture,
              mask: mask,
              retreat: r,
              card: false,
              alignment: Alignment.center,
              phase: ValueNotifier(i * step / sceneLoop.inSeconds),
            ).paint(Canvas(recorder), const Size(360, 640));
            final image = await recorder.endRecording().toImage(360, 640);
            return (await image.toByteData())!.buffer.asUint8List();
          }(),
      ];
    }

    // On a grey picture only the light on the waves is left.
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(const Color(0xFF808080), BlendMode.src);
    final grey = await recorder.endRecording().toImage(1080, 1920);
    for (final (id, x, y) in [('garden', 250, 520), ('beach', 300, 400), ('lake', 335, 420)]) {
      final frames = await film(Retreat.of(id)!, grey, 24, 0.25);
      var best = 0;
      var least = double.infinity;
      for (var d = -8; d <= 8; d++) {
        var apart = 0.0;
        for (var f = 0; f + 1 < frames.length; f++) {
          for (var dx = -20; dx <= 20; dx += 4) {
            for (var dy = -30; dy <= 30; dy += 2) {
              final at = (y + dy) * 360 + x + dx;
              apart += math.pow(frames[f][at * 4] - frames[f + 1][(at + d * 360) * 4], 2);
            }
          }
        }
        if (apart < least) (least, best) = (apart, d);
      }
      expect(best, inInclusiveRange(1, 7), reason: id);
    }

    // Blue water ends where the sand begins: that line moves both ways.
    final beach = Retreat.of('beach')!;
    final edges = [
      for (final f in await film(beach, await _image(beach.image), 12, 0.5))
        [
          for (var y = 420; y < 540; y++)
            if (f[(y * 360 + 200) * 4 + 2] >= f[(y * 360 + 200) * 4]) y,
        ].last,
    ];
    expect(edges.reduce(math.max) - edges.reduce(math.min), inInclusiveRange(5, 25));
  });

  testWidgets('scenes stand still on request', (tester) async {
    final moving = find.descendant(of: find.byType(MovingScene), matching: find.byType(Stack));
    final h = await Harness.start(tester);
    await h.go('/retreat/lake');
    expect(moving, findsOneWidget);
    h.container.read(prefsProvider.notifier).put('sceneMotion', false);
    await h.settle();
    expect(moving, findsNothing);
    h.container.read(prefsProvider.notifier).put('sceneMotion', true);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    await h.settle();
    expect(moving, findsNothing);
    expect(find.byType(RetreatImage), findsOneWidget);
    await h.end();
  });
}
