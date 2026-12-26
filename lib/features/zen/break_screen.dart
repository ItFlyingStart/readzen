import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../reader/reader_screen.dart' show formatDuration;
import 'ambience.dart';
import 'break_reminder.dart';
import 'retreats.dart';

enum BreakType {
  eyeRest([20]),
  blink([30]),
  eyesClosed([60, 120, 180, 300]),
  movement([120]),
  breathing([60, 120, 180]);

  const BreakType(this.seconds);
  final List<int> seconds;
}

IconData breakIcon(BreakType t) => switch (t) {
  BreakType.eyeRest => Icons.landscape_outlined,
  BreakType.blink => Icons.remove_red_eye_outlined,
  BreakType.eyesClosed => Icons.bedtime_outlined,
  BreakType.movement => Icons.directions_walk,
  BreakType.breathing => Icons.air,
};

String breakName(BuildContext context, BreakType t) => switch (t) {
  BreakType.eyeRest => context.l.eyeRest,
  BreakType.blink => context.l.blinkRelax,
  BreakType.eyesClosed => context.l.eyesClosed,
  BreakType.movement => context.l.movementBreak,
  BreakType.breathing => context.l.breathing,
};

String breakHint(BuildContext context, BreakType t) => switch (t) {
  BreakType.eyeRest => context.l.eyeRestHint,
  BreakType.blink => context.l.blinkHint,
  BreakType.eyesClosed => context.l.eyesClosedHint,
  BreakType.movement => context.l.movementHint,
  BreakType.breathing => context.l.breathingHint,
};

/// Pops with the route of the chosen break or retreat.
class BreakChoices extends StatelessWidget {
  const BreakChoices({super.key});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final t in BreakType.values)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(breakIcon(t)),
          title: Text(breakName(context, t)),
          onTap: () => Navigator.pop(context, '/break/${t.name}'),
        ),
      for (final r in Retreat.all)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: ClipOval(child: SizedBox.square(dimension: 32, child: RetreatImage(r.card))),
          title: Text(retreatName(context, r.id)),
          onTap: () => Navigator.pop(context, '/retreat/${r.id}'),
        ),
    ],
  );
}

/// Stores a break from start to finish, if the user allows it.
class BreakLog {
  BreakLog(this.db, {required this.enabled});
  final AppDatabase db;
  final bool enabled;
  Future<int>? _id;

  void started(String type, {String? retreat}) {
    if (!enabled || _id != null) return;
    _id = db
        .into(db.breakEvents)
        .insert(BreakEventsCompanion.insert(type: type, retreatId: Value(retreat), status: 'interrupted', startedAt: DateTime.now()));
  }

  Future<void> ended(String status) async {
    final id = await _id;
    _id = null;
    if (id == null) return;
    await (db.update(
      db.breakEvents,
    )..where((b) => b.id.equals(id))).write(BreakEventsCompanion(status: Value(status), endedAt: Value(DateTime.now())));
  }
}

class BreakScreen extends ConsumerStatefulWidget {
  const BreakScreen({super.key, required this.type});
  final BreakType type;
  @override
  ConsumerState<BreakScreen> createState() => _BreakScreenState();
}

class _BreakScreenState extends ConsumerState<BreakScreen> with WidgetsBindingObserver {
  final _watch = Stopwatch()..start();
  late BreakTimer _timer = _newTimer(widget.type.seconds.first);
  late final BreakLog _log;
  late final Ambience _ambience;
  Timer? _tick;
  bool _started = false;
  bool _done = false;
  bool _dark = false;

  BreakTimer _newTimer(int seconds) => BreakTimer(Duration(seconds: seconds), () => _watch.elapsed);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _log = BreakLog(ref.read(dbProvider), enabled: ref.read(prefsProvider).trackBreaks);
    _ambience = Ambience(ref.read(soundPlayerProvider)(), ref.read(audioFocusProvider));
    // Nothing to set up for a fixed-length break, so begin at once.
    if (widget.type.seconds.length == 1) _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    if (_started && !_done) unawaited(_log.ended('skipped'));
    unawaited(_ambience.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _ambience.pause();
    if (state == AppLifecycleState.resumed) _play();
  }

  void _start() {
    _started = true;
    _timer.start();
    _log.started(widget.type.name);
    _tick ??= Timer.periodic(const Duration(milliseconds: 250), (_) => _update());
    _play();
  }

  bool get _hasSound => widget.type == BreakType.eyesClosed || widget.type == BreakType.breathing;

  void _play() {
    final prefs = ref.read(prefsProvider);
    if (!_hasSound || !prefs.breakSound || !_timer.running || _done) return;
    final sound = widget.type == BreakType.breathing ? RetreatSound.waves : RetreatSound.wind;
    _ambience.play(sound.asset, prefs.breakVolume, () {});
  }

  void _toggle() {
    setState(() => _timer.running ? _timer.pause() : _timer.start());
    _timer.running ? _play() : _ambience.pause();
  }

  void _update() {
    if (_done) return;
    final darkens = widget.type == BreakType.eyeRest || widget.type == BreakType.eyesClosed;
    _dark = darkens && _timer.running && _timer.spent.inSeconds >= 4;
    if (_timer.done) {
      _done = true;
      _dark = false;
      _tick?.cancel();
      _ambience.pause();
      _log.ended('completed');
      HapticFeedback.mediumImpact(); // noticeable without looking
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final t = widget.type;
    final prefs = ref.watch(prefsProvider);
    // Look-away breaks are dark and still on purpose.
    final scheme = appTheme(Brightness.dark);
    return Theme(
      data: scheme.copyWith(scaffoldBackgroundColor: _dark ? Colors.black : Tokens.background),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            leading: _dark
                ? const SizedBox.shrink()
                : IconButton(tooltip: l.close, icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context, _done)),
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Opacity(
                  opacity: _dark ? 0.45 : 1,
                  child: Column(
                    spacing: 20,
                    children: [
                      Headline(
                        _done ? l.breakDone : breakName(context, t),
                        style: context.type.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      if (!_done)
                        Text(
                          breakHint(context, t),
                          style: context.type.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      if (!_done && t == BreakType.breathing) _Breath(_timer.spent, active: _started && _timer.running),
                      if (_started && !_done) ...[
                        Semantics(
                          label: l.timeRemaining(formatDuration(_timer.remaining)),
                          excludeSemantics: true,
                          child: Text(
                            formatDuration(_timer.remaining + const Duration(milliseconds: 999)),
                            style: context.type.displayMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                          ),
                        ),
                        Wrap(
                          spacing: 12,
                          alignment: WrapAlignment.center,
                          children: [
                            FilledButton.tonal(onPressed: _toggle, child: Text(_timer.running ? l.pause : l.resume)),
                            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.skip)),
                          ],
                        ),
                      ],
                      if (!_started) ...[
                        Wrap(
                          spacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final s in t.seconds)
                              ChoiceChip(
                                label: Text(l.minutesShort(s ~/ 60)),
                                selected: _timer.duration.inSeconds == s,
                                onSelected: (_) => setState(() => _timer = _newTimer(s)),
                              ),
                          ],
                        ),
                        if (_hasSound)
                          SwitchListTile(
                            title: Text(l.ambientSound),
                            value: prefs.breakSound,
                            onChanged: (v) => ref.read(prefsProvider.notifier).put('breakSound', v),
                          ),
                        FilledButton(onPressed: () => setState(_start), child: Text(l.start)),
                      ],
                      if (_done) FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.continueLabel)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A slow cue to follow or ignore, without holding the breath. With reduced
/// motion only the words change.
class _Breath extends StatelessWidget {
  const _Breath(this.spent, {required this.active});
  final Duration spent;
  final bool active;
  @override
  Widget build(BuildContext context) {
    final inward = (spent.inSeconds ~/ 5).isEven;
    final still = context.reducedMotion;
    final size = still ? 170.0 : (active && inward ? 210.0 : 130.0);
    Widget ring(double by, double alpha) => AnimatedContainer(
      duration: still ? Duration.zero : Duration(seconds: active ? 5 : 1),
      curve: Curves.easeInOut,
      width: size + by,
      height: size + by,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.primary.withValues(alpha: alpha),
      ),
    );
    return SizedBox.square(
      dimension: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ring(56, 0.07),
          ring(28, 0.10),
          ring(0, 0.18),
          if (active)
            SizedBox(
              width: 120,
              child: Text(inward ? context.l.breatheIn : context.l.breatheOut, textAlign: TextAlign.center, style: context.type.titleLarge),
            )
          else
            Icon(Icons.air, size: 36, color: context.colors.primary),
        ],
      ),
    );
  }
}
