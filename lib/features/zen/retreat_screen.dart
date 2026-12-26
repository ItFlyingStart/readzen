import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../reader/reader_screen.dart' show formatDuration;
import 'ambience.dart';
import 'break_reminder.dart';
import 'break_screen.dart';
import 'moving_scene.dart';
import 'retreats.dart';

class RetreatScreen extends ConsumerStatefulWidget {
  const RetreatScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<RetreatScreen> createState() => _RetreatScreenState();
}

class _RetreatScreenState extends ConsumerState<RetreatScreen> with WidgetsBindingObserver {
  late final Retreat _retreat = Retreat.of(widget.id) ?? Retreat.all.first;
  final _watch = Stopwatch()..start();
  late BreakTimer _timer = _newTimer(3);
  late final BreakLog _log;
  late final Ambience _ambience;
  Timer? _tick;
  bool _started = false;
  bool _done = false;

  /// Sound is off until the user asks for it.
  bool _sound = false;

  /// While a retreat runs, its controls hide so that only the scene is left.
  bool _controls = true;
  Duration _shownAt = Duration.zero;
  static const _hideAfter = Duration(seconds: 5);

  BreakTimer _newTimer(int minutes) => BreakTimer(Duration(minutes: minutes), () => _watch.elapsed);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final prefs = ref.read(prefsProvider);
    _sound = prefs.breakSound;
    _log = BreakLog(ref.read(dbProvider), enabled: prefs.trackBreaks);
    _ambience = Ambience(ref.read(soundPlayerProvider)(), ref.read(audioFocusProvider));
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
    if (state == AppLifecycleState.paused && _started && !_done) _pause();
  }

  Future<void> _play() async {
    if (!_sound || !_timer.running) return;
    await _ambience.play(_retreat.sound.asset, ref.read(prefsProvider).breakVolume, _pause);
    if (mounted) setState(() {});
  }

  void _show() {
    _controls = true;
    _shownAt = _watch.elapsed;
  }

  void _start() {
    _show();
    _started = true;
    _timer.start();
    _log.started('retreat', retreat: _retreat.id);
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (_timer.done && !_done) {
        _done = true;
        _tick?.cancel();
        _ambience.pause();
        _log.ended('completed');
      }
      if (_timer.running && _watch.elapsed - _shownAt > _hideAfter) _controls = false;
      setState(() {});
    });
    _play();
    setState(() {});
  }

  void _pause() {
    _show();
    _timer.pause();
    _ambience.pause();
    if (mounted) setState(() {});
  }

  void _resume() {
    _show();
    _timer.start();
    _play();
    setState(() {});
  }

  void _setSound(bool on) {
    setState(() {
      _sound = on;
      _show();
    });
    ref.read(prefsProvider.notifier).put('breakSound', on);
    on ? _play() : _ambience.pause();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Theme(
      data: appTheme(Brightness.dark),
      child: Builder(
        builder: (context) {
          // Hidden controls would be unreachable with a screen reader.
          final show = _controls || !_started || _done || !_timer.running || MediaQuery.accessibleNavigationOf(context);
          return Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  excludeFromSemantics: true,
                  onTap: () => setState(() => _controls ? _controls = false : _show()),
                  child: MovingScene(
                    _retreat,
                    // The subject sits in the upper half of the portrait scenes.
                    alignment: MediaQuery.orientationOf(context) == Orientation.landscape ? const Alignment(0, -0.6) : Alignment.center,
                  ),
                ),
                if (show) const Scrim(from: 0.45),
                SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Visibility(
                          visible: show,
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _round(Icons.arrow_back, l.leaveRetreat, () => Navigator.pop(context, _done)),
                              if (!_done)
                                _round(
                                  _sound ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                                  _sound ? l.soundOff : l.soundOn,
                                  () => _setSound(!_sound),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: AnimatedSwitcher(
                            duration: context.reducedMotion ? Duration.zero : const Duration(milliseconds: 300),
                            child: _started ? _session(context, show) : _setup(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _round(IconData icon, String label, VoidCallback run) => IconButton(
    style: IconButton.styleFrom(
      fixedSize: const Size.square(48),
      backgroundColor: Tokens.surface.withValues(alpha: 0.85),
      foregroundColor: Tokens.text,
    ),
    tooltip: label,
    onPressed: run,
    icon: Icon(icon),
  );

  Widget _setup(BuildContext context) {
    final l = context.l;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Material(
          color: Tokens.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Headline(retreatName(context, _retreat.id)),
                const SizedBox(height: 4),
                Text(retreatHint(context, _retreat.id), style: context.type.bodySmall),
                const SizedBox(height: 16),
                Semantics(
                  label: l.duration,
                  container: true,
                  explicitChildNodes: true,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final m in [1, 3, 5, 10])
                        ChoiceChip(
                          label: Text(l.minutesShort(m)),
                          selected: _timer.duration.inMinutes == m,
                          onSelected: (_) => setState(() => _timer = _newTimer(m)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.ambientSound),
                  subtitle: Text(_ambience.failed ? l.soundUnavailable : soundName(context, _retreat.sound)),
                  value: _sound,
                  onChanged: _setSound,
                ),
                if (_sound) _volume(context),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _start,
                  child: Text(l.beginRetreat, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _volume(BuildContext context) => Semantics(
    label: context.l.volume,
    child: Slider(
      value: ref.watch(prefsProvider).breakVolume,
      onChanged: (v) {
        _show();
        ref.read(prefsProvider.notifier).put('breakVolume', v);
        _ambience.setVolume(v);
      },
    ),
  );

  Widget _session(BuildContext context, bool show) {
    final l = context.l;
    final time = formatDuration(_timer.remaining + const Duration(milliseconds: 999));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        spacing: 16,
        children: [
          if (_done) ...[
            Semantics(
              liveRegion: true,
              child: Headline(l.breakDone, style: context.type.headlineMedium, textAlign: TextAlign.center),
            ),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.continueLabel)),
          ] else ...[
            Semantics(
              label: l.timeRemaining(time),
              excludeSemantics: true,
              child: Text(
                time,
                style: (show ? context.type.displayMedium : context.type.titleMedium)?.copyWith(
                  color: Tokens.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  shadows: const [
                    Shadow(blurRadius: 12, color: Tokens.background),
                    Shadow(blurRadius: 3, color: Tokens.background),
                  ],
                ),
              ),
            ),
            if (show) ...[
              if (_sound && _ambience.failed) Text(l.soundUnavailable),
              if (_sound && !_ambience.failed) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: _volume(context)),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: _timer.running ? _pause : _resume,
                    icon: Icon(_timer.running ? Icons.pause : Icons.play_arrow),
                    label: Text(_timer.running ? l.pause : l.resume),
                  ),
                  FilledButton.tonal(onPressed: () => Navigator.pop(context, false), child: Text(l.endRetreat)),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
