import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart' hide TextSpan;
import 'package:flutter/painting.dart' as painting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/system/system_channel.dart';
import '../../core/theme/app_theme.dart';
import '../../engines/asr/speech_recognizer.dart';
import '../../engines/assessment/reading_assessment.dart';
import '../../engines/sound_player.dart';
import '../../engines/tts/local_tts.dart';
import '../../core/text/segmentation.dart';
import '../narration/narration_bar.dart' show languageName;
import '../reader/reader_screen.dart' show formatDuration;
import 'model_store.dart';
import 'recorder.dart';
import 'recording_store.dart';

enum SpeakState { ready, recording, recorded, analyzing }

class SpeakScreen extends ConsumerStatefulWidget {
  const SpeakScreen({super.key, required this.bookId, required this.chapter, required this.start, required this.end});
  final int bookId;
  final int chapter;
  final int start;
  final int end;
  @override
  ConsumerState<SpeakScreen> createState() => _SpeakScreenState();
}

const _maxLength = Duration(minutes: 3);

class _SpeakScreenState extends ConsumerState<SpeakScreen> with WidgetsBindingObserver {
  late final VoiceRecorder _recorder;
  late final SpeechRecognizer _recognizer;
  late final LocalTts _tts;
  late final SoundPlayer _player;
  late final RecordingStore _store;

  String? _reference;
  String _language = 'en';
  SpeakState _state = SpeakState.ready;
  String? _file;
  bool _saved = false;
  bool _speaking = false;
  bool _replaying = false;
  final _levels = <double>[];
  final _elapsed = Stopwatch();
  ReadingAssessment? _result;
  String _transcript = '';
  String? _message;

  @override
  void initState() {
    super.initState();
    // Read now, because they are needed while the screen is being disposed.
    _recorder = ref.read(recorderProvider);
    _recognizer = ref.read(recognizerProvider);
    _tts = ref.read(ttsProvider);
    _player = ref.read(soundPlayerProvider)();
    _store = RecordingStore(ref.read(dbProvider), ref.read(storageProvider));
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(dbProvider);
    final book = await (db.select(db.books)..where((b) => b.id.equals(widget.bookId))).getSingleOrNull();
    final chapter = await (db.select(
      db.chapters,
    )..where((c) => c.bookId.equals(widget.bookId) & c.ordinal.equals(widget.chapter))).getSingleOrNull();
    if (!mounted || book == null || chapter == null) return;
    setState(() {
      _reference = chapter.content.substring(widget.start, widget.end);
      _language = book.language.isEmpty ? Localizations.localeOf(context).languageCode : book.language;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_close());
    super.dispose();
  }

  Future<void> _close() async {
    _recognizer.cancel();
    if (_speaking) await _tts.stop();
    await _player.dispose();
    if (_state == SpeakState.recording) await _recorder.cancel();
    // Recordings are kept only when the user saved them.
    if (_file != null && !_saved) await _store.deleteFile(_file!);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.hidden && state != AppLifecycleState.paused) return;
    if (_state == SpeakState.recording) _stop();
    _tts.stop();
    _player.stop();
  }

  Future<void> _playReference() async {
    if (_speaking) return _tts.stop();
    final l = context.l;
    setState(() {
      _speaking = true;
      _message = null;
    });
    try {
      final voices = await _tts.offlineVoices(_language);
      if (!mounted) return;
      if (voices.isEmpty) {
        _message = l.noOfflineVoice(languageName(context, _language));
      } else {
        final p = ref.read(prefsProvider).narration(_language);
        final voice = voices.where((v) => v.name == p.voice).firstOrNull ?? voices.first;
        final text = _reference!;
        for (final part in chunk(text, TextSpanRange(0, text.length), await _tts.maxLength(voice))) {
          final finished = await _tts.speak(text.substring(part.start, part.end), voice: voice, rate: p.rate, pitch: p.pitch, volume: p.volume);
          if (!finished) break;
        }
      }
    } catch (_) {
      _message = l.speechFailed;
    }
    if (mounted) setState(() => _speaking = false);
  }

  Future<void> _record() async {
    final l = context.l;
    final prefs = ref.read(prefsProvider);
    if (!prefs.speakConsent) {
      final yes = await confirm(context, title: l.micTitle, body: l.micBody, action: l.agree);
      if (!yes) return;
      await ref.read(prefsProvider.notifier).put('speakConsent', true);
    }
    await _tts.stop();
    await _player.stop();
    if (!await _recorder.requestPermission()) {
      if (mounted) setState(() => _message = l.micDenied);
      return;
    }
    final free = await SystemChannel.freeSpace();
    if (!mounted) return;
    if (free != null && free < 50 * 1024 * 1024) return setState(() => _message = l.lowStorage);
    await _discard();
    final name = '${DateTime.now().microsecondsSinceEpoch}.wav';
    _file = name;
    _levels.clear();
    _elapsed.reset();
    try {
      await _recorder.start(
        _store.pathOf(name),
        onLevel: (v) {
          if (!mounted || _state != SpeakState.recording) return;
          setState(() => _levels.add(v));
          if (_elapsed.elapsed >= _maxLength) _stop();
        },
        onInterrupted: _stop,
      );
    } catch (_) {
      _file = null;
      if (mounted) setState(() => _message = l.recordingFailed);
      return;
    }
    if (!mounted) {
      // Left the screen while the microphone was opening.
      await _recorder.cancel();
      return _store.deleteFile(name);
    }
    _elapsed.start();
    setState(() {
      _state = SpeakState.recording;
      _message = null;
    });
  }

  Future<void> _stop() async {
    if (_state != SpeakState.recording) return;
    _state = SpeakState.recorded;
    _elapsed.stop();
    await _recorder.stop();
    if (mounted) setState(() {});
  }

  Future<void> _cancelRecording() async {
    _state = SpeakState.ready;
    _elapsed.stop();
    await _recorder.cancel();
    await _discard();
  }

  Future<void> _discard() async {
    final f = _file;
    _file = null;
    if (f != null && !_saved) await _store.deleteFile(f);
    _saved = false;
    _result = null;
    _transcript = '';
    if (mounted) setState(() => _state = SpeakState.ready);
  }

  Future<void> _replay() async {
    if (_replaying) return _player.stop();
    setState(() => _replaying = true);
    try {
      await _player.playFile(_store.pathOf(_file!));
    } catch (_) {
      if (mounted) _message = context.l.recordingFailed;
    }
    if (mounted) setState(() => _replaying = false);
  }

  Future<void> _analyze(SpeechModel model) async {
    final l = context.l;
    setState(() {
      _state = SpeakState.analyzing;
      _message = null;
    });
    try {
      final t = await _recognizer.transcribe(
        wavPath: _store.pathOf(_file!),
        modelFolder: ModelStore(ref.read(dbProvider), ref.read(storageProvider)).folderOf(model),
        language: _language,
      );
      _transcript = t.text;
      _result = assess(_reference!, t.text, t.activity);
    } on RecognizerCancelled {
      // Cancelled by the user; the recording is still there.
    } catch (_) {
      _message = l.analysisFailed;
    }
    if (mounted) setState(() => _state = SpeakState.recorded);
  }

  Future<void> _save() async {
    final db = ref.read(dbProvider);
    final result = _result;
    await db.transaction(() async {
      final id = await db
          .into(db.recordings)
          .insert(
            RecordingsCompanion.insert(
              bookId: widget.bookId,
              chapter: widget.chapter,
              rangeStart: widget.start,
              rangeEnd: widget.end,
              fileName: _file!,
              durationMs: _elapsed.elapsedMilliseconds,
              language: _language,
              createdAt: DateTime.now(),
            ),
          );
      if (result != null) {
        await db
            .into(db.assessments)
            .insert(
              AssessmentsCompanion.insert(
                recordingId: id,
                engine: _recognizer.engine,
                language: _language,
                transcript: _transcript,
                result: jsonEncode(result.toJson()),
                createdAt: DateTime.now(),
              ),
            );
      }
    });
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final models = ref.watch(modelsProvider).value ?? const [];
    final model = models.where((m) => supportsLanguage(m, _language)).firstOrNull;
    final reference = _reference;
    final busy = _state == SpeakState.recording || _state == SpeakState.analyzing;
    return Scaffold(
      appBar: AppBar(title: Text(l.practiseAloud)),
      body: reference == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: _result == null
                        ? Text(reference, style: context.type.bodyLarge?.copyWith(height: 1.6, fontFamily: Fonts.book))
                        : AssessedText(reference: reference, words: _result!.alignment.words),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!busy)
                      OutlinedButton.icon(
                        onPressed: _playReference,
                        icon: Icon(_speaking ? Icons.stop : Icons.volume_up_outlined),
                        label: Text(_speaking ? l.stop : l.hearExample),
                      ),
                    if (!busy)
                      FilledButton.icon(
                        onPressed: _record,
                        icon: const Icon(Icons.mic),
                        label: Text(_state == SpeakState.ready ? l.record : l.recordAgain),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(l.exampleNote, style: context.type.bodySmall),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Semantics(liveRegion: true, child: Text(_message!, style: TextStyle(color: context.colors.secondary))),
                  ),
                if (_state != SpeakState.ready) ...[
                  const SizedBox(height: 12),
                  _RecordingPanel(levels: _levels, active: _state == SpeakState.recording, elapsed: _elapsed.elapsed),
                ],
                if (_state == SpeakState.recording)
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.icon(onPressed: _stop, icon: const Icon(Icons.stop), label: Text(l.stopRecording)),
                      TextButton(onPressed: _cancelRecording, child: Text(l.cancel)),
                    ],
                  ),
                if (_state == SpeakState.analyzing)
                  ListTile(
                    leading: const CircularProgressIndicator(),
                    title: Text(l.analyzing),
                    trailing: TextButton(onPressed: _recognizer.cancel, child: Text(l.cancel)),
                  ),
                if (_state == SpeakState.recorded) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _replay,
                        icon: Icon(_replaying ? Icons.stop : Icons.play_arrow),
                        label: Text(_replaying ? l.stop : l.replay),
                      ),
                      if (_result == null && model != null)
                        FilledButton.tonal(onPressed: () => _analyze(model), child: Text(l.analyze)),
                      if (!_saved) OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save_outlined), label: Text(l.save)),
                      if (!_saved) TextButton(onPressed: _discard, child: Text(l.delete)),
                    ],
                  ),
                  Text(_saved ? l.recordingSaved : l.notSavedNote, style: context.type.bodySmall),
                  if (model == null) _noModel(context),
                ],
                if (_result case final r?) ...[const SizedBox(height: 16), _ResultCard(r)],
              ],
            ),
    );
  }

  Widget _noModel(BuildContext context) => Card(
    margin: const EdgeInsets.only(top: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            const {'en', 'nl'}.contains(_language)
                ? context.l.noModelFor(languageName(context, _language))
                : context.l.languageNotSupported(languageName(context, _language)),
          ),
          TextButton(onPressed: () => context.push('/settings'), child: Text(context.l.settings)),
        ],
      ),
    ),
  );
}

class _RecordingPanel extends StatelessWidget {
  const _RecordingPanel({required this.levels, required this.active, required this.elapsed});
  final List<double> levels;
  final bool active;
  final Duration elapsed;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              if (active) const Icon(Icons.fiber_manual_record, color: Color(0xFFE5484D)),
              const SizedBox(width: 8),
              Expanded(child: Semantics(liveRegion: active, child: Text(active ? context.l.recording : context.l.yourRecording))),
              Text(formatDuration(elapsed)),
            ],
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: CustomPaint(size: const Size(double.infinity, 56), painter: _Waveform(levels, levels.length, context.colors.primary)),
          ),
        ],
      ),
    ),
  );
}

class _Waveform extends CustomPainter {
  const _Waveform(this.levels, this.count, this.color);
  final List<double> levels;

  /// Compared for repainting, because [levels] grows in place.
  final int count;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final bars = (size.width / 5).floor();
    final from = math.max(0, levels.length - bars);
    final p = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = from; i < levels.length; i++) {
      final x = (i - from) * 5 + 2.0;
      final h = math.max(2, levels[i] * size.height) / 2;
      canvas.drawLine(Offset(x, size.height / 2 - h), Offset(x, size.height / 2 + h), p);
    }
  }

  @override
  bool shouldRepaint(_Waveform old) => old.count != count || old.color != color;
}

/// The reference text with each word's result. Results differ by underline
/// style and strike-through as well as colour, and are listed for screen readers.
class AssessedText extends StatefulWidget {
  const AssessedText({super.key, required this.reference, required this.words});
  final String reference;
  final List<AssessedWord> words;
  @override
  State<AssessedText> createState() => _AssessedTextState();
}

class _AssessedTextState extends State<AssessedText> {
  final _taps = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final t in _taps) {
      t.dispose();
    }
    super.dispose();
  }

  TextStyle? _style(WordResult r, ColorScheme c) => switch (r) {
    WordResult.match => null,
    WordResult.uncertain => TextStyle(decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dotted, decorationColor: c.outline),
    WordResult.substituted => TextStyle(
      color: c.secondary,
      fontWeight: FontWeight.bold,
      decoration: TextDecoration.underline,
      decorationStyle: TextDecorationStyle.wavy,
      decorationColor: c.secondary,
    ),
    WordResult.omitted => TextStyle(color: c.onSurfaceVariant, decoration: TextDecoration.lineThrough),
  };

  @override
  Widget build(BuildContext context) {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
    final l = context.l;
    final text = widget.reference;
    final spans = <painting.TextSpan>[];
    var at = 0;
    for (final w in widget.words) {
      if (w.range.start > at) spans.add(painting.TextSpan(text: text.substring(at, w.range.start)));
      TapGestureRecognizer? tap;
      if (w.result != WordResult.match) {
        final word = text.substring(w.range.start, w.range.end);
        tap = TapGestureRecognizer()
          ..onTap = () => toast(context, w.heard == null ? l.wordNotHeard(word) : l.wordHeardAs(word, w.heard!));
        _taps.add(tap);
      }
      spans.add(
        painting.TextSpan(text: text.substring(w.range.start, w.range.end), style: _style(w.result, context.colors), recognizer: tap),
      );
      at = w.range.end;
    }
    spans.add(painting.TextSpan(text: text.substring(at)));
    String list(WordResult r) => [for (final w in widget.words) if (w.result == r) text.substring(w.range.start, w.range.end)].join(', ');
    Widget legend(String label, WordResult r) => Text.rich(
      painting.TextSpan(
        children: [painting.TextSpan(text: label, style: _style(r, context.colors)), painting.TextSpan(text: ' (${widget.words.where((w) => w.result == r).length})')],
      ),
      semanticsLabel: '$label: ${list(r).isEmpty ? '0' : list(r)}',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text.rich(
          painting.TextSpan(children: spans),
          semanticsLabel: text,
          style: context.type.bodyLarge?.copyWith(height: 1.8, fontFamily: Fonts.book),
        ),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            legend(l.legendDifferent, WordResult.substituted),
            legend(l.legendMissing, WordResult.omitted),
            legend(l.legendUncertain, WordResult.uncertain),
          ],
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard(this.r);
  final ReadingAssessment r;
  @override
  Widget build(BuildContext context) {
    final l = context.l;
    Widget row(String label, String value) => MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [Expanded(child: Text(label)), const SizedBox(width: 12), Text(value, style: context.type.titleMedium)]),
      ),
    );
    final accuracy = r.alignment.accuracy;
    final weak = r.limitations.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.readingEstimate, style: context.type.titleMedium),
            const SizedBox(height: 8),
            for (final x in r.limitations)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(switch (x) {
                      Limitation.noSpeech => l.limitNoSpeech,
                      Limitation.shortClip => l.limitShort,
                      Limitation.noise => l.limitNoise,
                    }),
                  ),
                ],
              ),
            if (!r.limitations.contains(Limitation.noSpeech)) ...[
              row(l.wordsRecognized, accuracy == null ? '–' : '${weak ? '~' : ''}${(accuracy * 100).round()}%'),
              row(l.completion, '${(r.completion * 100).round()}%'),
              row(l.paceLabel, r.wordsPerMinute == null ? '–' : l.wpm(r.wordsPerMinute!.round())),
              row(l.pauses, r.pauses.isEmpty ? '0' : l.pausesValue(r.pauses.length, r.pauses.reduce(math.max).toStringAsFixed(1))),
              row(l.repetitions, '${r.alignment.repeated.length}'),
            ],
            const SizedBox(height: 8),
            Text(l.assessmentNote, style: context.type.bodySmall),
          ],
        ),
      ),
    );
  }
}
