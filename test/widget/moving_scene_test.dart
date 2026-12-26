import 'dart:io';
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
