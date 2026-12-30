import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// The bundled retreats. Sources and licences are in docs/ASSETS.md.
class Retreat {
  const Retreat(this.id, this.sound, this.air, this.water, this._cardTop);

  /// Stored with finished breaks, so it must not change.
  final String id;
  final RetreatSound sound;

  /// What the blue part of the mask moves.
  final SceneAir air;

  /// How its water moves.
  final SceneWater water;

  /// Where the card was cut from the scene, in pixels of its 1920.
  final int _cardTop;
  Rect get cardFrame => Rect.fromLTWH(0, _cardTop / 1920, 1, 810 / 1920);

  /// Portrait scene for the full screen.
  String get image => 'assets/retreats/$id.webp';

  /// Landscape crop for cards.
  String get card => 'assets/retreats/${id}_card.webp';

  /// Which parts of the scene move, made by tool/scene_masks.py.
  String get mask => 'assets/retreats/${id}_mask.webp';

  static const all = [
    Retreat('garden', RetreatSound.stream, SceneAir.mist, SceneWater.calm, 330),
    Retreat('beach', RetreatSound.waves, SceneAir.mist, SceneWater.shore, 230),
    Retreat('lake', RetreatSound.wind, SceneAir.mist, SceneWater.calm, 300),
    Retreat('waterfall', RetreatSound.stream, SceneAir.mist, SceneWater.falls, 160),
    Retreat('forest', RetreatSound.wind, SceneAir.light, SceneWater.calm, 230),
    Retreat('observatory', RetreatSound.wind, SceneAir.stars, SceneWater.calm, 430),
  ];
  static final featured = of('lake')!;
  static Retreat? of(String id) => all.where((r) => r.id == id).firstOrNull;
}

/// The order is known to shaders/scene.frag.
enum SceneAir { mist, light, stars }

/// The order is known to shaders/scene.frag.
enum SceneWater { calm, shore, falls }

enum RetreatSound {
  stream,
  waves,
  wind;

  String get asset => 'assets/ambience/$name.wav';
}

String soundName(BuildContext context, RetreatSound s) => switch (s) {
  RetreatSound.stream => context.l.soundStream,
  RetreatSound.waves => context.l.soundWaves,
  RetreatSound.wind => context.l.soundWind,
};

String retreatName(BuildContext context, String id) => switch (id) {
  'garden' => context.l.retreatGarden,
  'beach' => context.l.retreatBeach,
  'lake' => context.l.retreatLake,
  'waterfall' => context.l.retreatWaterfall,
  'forest' => context.l.retreatForest,
  _ => context.l.retreatObservatory,
};

String retreatHint(BuildContext context, String id) => switch (id) {
  'garden' => context.l.retreatGardenHint,
  'beach' => context.l.retreatBeachHint,
  'lake' => context.l.retreatLakeHint,
  'waterfall' => context.l.retreatWaterfallHint,
  'forest' => context.l.retreatForestHint,
  _ => context.l.retreatObservatoryHint,
};

/// A decorative scene, with a plain fill while it loads or if it cannot be read.
class RetreatImage extends StatelessWidget {
  const RetreatImage(this.asset, {super.key, this.alignment = Alignment.center});
  final String asset;
  final Alignment alignment;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ColoredBox(
      color: context.colors.surfaceContainerHighest,
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        alignment: alignment,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.expand(),
      ),
    ),
  );
}

/// Darkens the lower part of a photo so text on it stays readable.
class Scrim extends StatelessWidget {
  const Scrim({super.key, this.from = 0.3});
  final double from;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [from, 0.7, 1],
          colors: [
            Tokens.background.withValues(alpha: 0),
            Tokens.background.withValues(alpha: 0.72),
            Tokens.background.withValues(alpha: 0.92),
          ],
        ),
      ),
      child: const SizedBox.expand(),
    ),
  );
}

/// A photo with a title and short text over its darkened lower edge. It grows
/// with the text, so large type is never cut off.
class PhotoHero extends StatelessWidget {
  const PhotoHero({super.key, required this.scene, required this.child, this.onTap, this.label});
  final Widget scene;
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: label,
    excludeSemantics: label != null,
    onTap: label == null ? null : onTap,
    child: Material(
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(Radii.card),
      color: Tokens.surface,
      child: LayoutBuilder(
        builder: (context, box) => ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.min(box.maxWidth * 9 / 16, math.max(180, MediaQuery.sizeOf(context).height * 0.45))),
          child: Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Positioned.fill(child: scene),
              // The shade grows with the text, so its first line is covered too.
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.18, 1],
                    colors: [
                      for (final a in [0.0, 0.62, 0.9]) Tokens.background.withValues(alpha: a),
                    ],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 44, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: DefaultTextStyle.merge(
                      style: const TextStyle(color: Tokens.text),
                      child: child,
                    ),
                  ),
                ),
              ),
              if (onTap != null)
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: onTap),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
