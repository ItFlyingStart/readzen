import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../reader/reader_screen.dart' show formatDuration;
import 'ambience.dart';
import 'break_reminder.dart';
import 'break_screen.dart';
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
    await _ambience.play(_retreat.audio, ref.read(prefsProvider).breakVolume, _pause);
    if (mounted) setState(() {});
  }

  void _start() {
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
      setState(() {});
    });
    _play();
    setState(() {});
  }

  void _pause() {
    _timer.pause();
    _ambience.pause();
    if (mounted) setState(() {});
  }

  void _resume() {
    _timer.start();
    _play();
    setState(() {});
  }

  void _setSound(bool on) {
    setState(() => _sound = on);
    ref.read(prefsProvider.notifier).put('breakSound', on);
    on ? _play() : _ambience.pause();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final volume = ref.watch(prefsProvider).breakVolume;
    return Theme(
      data: appTheme(Brightness.dark),
      child: Builder(
        builder: (context) => Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                child: Image.asset(_retreat.image, fit: BoxFit.cover, errorBuilder: (_, _, _) => RetreatScene(_retreat.id)),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.topStart,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: IconButton.filled(
                          style: IconButton.styleFrom(backgroundColor: const Color(0xCC101B2B), foregroundColor: Tokens.text),
                          tooltip: l.leaveRetreat,
                          onPressed: () => Navigator.pop(context, _done),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Material(
                            color: const Color(0xE0101B2B),
                            borderRadius: BorderRadius.circular(20),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 10,
                                children: [
                                  Text(retreatName(context, _retreat.id), style: context.type.titleLarge, textAlign: TextAlign.center),
                                  if (!_started)
                                    Wrap(
                                      spacing: 8,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        for (final m in [1, 3, 5, 10])
                                          ChoiceChip(
                                            label: Text(l.minutesShort(m)),
                                            selected: _timer.duration.inMinutes == m,
                                            onSelected: (_) => setState(() => _timer = _newTimer(m)),
                                          ),
                                      ],
                                    )
                                  else if (_done)
                                    Text(l.breakDone, textAlign: TextAlign.center)
                                  else
                                    Semantics(
                                      label: l.timeRemaining(formatDuration(_timer.remaining)),
                                      excludeSemantics: true,
                                      child: Text(
                                        formatDuration(_timer.remaining),
                                        textAlign: TextAlign.center,
                                        style: context.type.headlineMedium,
                                      ),
                                    ),
                                  if (!_done) ...[
                                    SwitchListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(l.ambientSound),
                                      subtitle: _ambience.failed ? Text(l.soundUnavailable) : null,
                                      value: _sound,
                                      onChanged: _setSound,
                                    ),
                                    if (_sound)
                                      Semantics(
                                        label: l.volume,
                                        child: Slider(
                                          value: volume,
                                          onChanged: (v) {
                                            ref.read(prefsProvider.notifier).put('breakVolume', v);
                                            _ambience.setVolume(v);
                                          },
                                        ),
                                      ),
                                  ],
                                  FilledButton(
                                    onPressed: _done
                                        ? () => Navigator.pop(context, true)
                                        : !_started
                                        ? _start
                                        : _timer.running
                                        ? _pause
                                        : _resume,
                                    child: Text(
                                      _done
                                          ? l.continueLabel
                                          : !_started
                                          ? l.start
                                          : _timer.running
                                          ? l.pause
                                          : l.resume,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
