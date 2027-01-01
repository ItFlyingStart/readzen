import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/text/segmentation.dart';
import '../../core/theme/app_theme.dart';
import '../goals/active_reading_clock.dart';
import 'course.dart';

enum _Step { intro, reading, recall, questions, result }

/// Reads one text and asks about it. Without a [lesson] it is a speed test.
///
/// Pops with the id of the lesson to go on with, if the reader chose that.
class ExerciseScreen extends ConsumerStatefulWidget {
  const ExerciseScreen({super.key, this.lesson});
  final String? lesson;
  @override
  ConsumerState<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends ConsumerState<ExerciseScreen> with WidgetsBindingObserver {
  _Step _step = _Step.intro;
  Course? _course;
  late Passage _passage;
  late Exercise _exercise;
  late bool _readBefore;
  late int _ownSpeed;
  late ActiveReadingClock _clock;
  late List<Question> _questions;

  /// The order in which the answers are shown, and the chosen one per question.
  late List<List<String>> _answers;
  late List<String?> _chosen;
  late int _wpm;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock = ActiveReadingClock(ref.read(monotonicProvider), inactivity: const Duration(minutes: 10));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      state == AppLifecycleState.resumed ? _clock.resume('away') : _clock.pause('away');

  void _prepare(Course course, List<SpeedResult> results, List<ReadingSession> sessions) {
    _course = course;
    _exercise = course.lesson(widget.lesson)?.exercise ?? Exercise.test;
    _passage = nextPassage(course, results);
    _readBefore = results.any((r) => r.passage == _passage.id);
    _ownSpeed = ownSpeed(results, sessions);
    _questions = _exercise == Exercise.skim ? [_passage.main] : _passage.questions;
    _answers = [for (final q in _questions) q.answers.toList()..shuffle()];
    _chosen = List.filled(_questions.length, null);
  }

  void _go(_Step step) {
    setState(() => _step = step);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _start() {
    _clock.start();
    _go(_Step.reading);
  }

  void _finishReading() {
    _wpm = wordsPerMinute(_passage.words, _clock.elapsed);
    _go(_exercise == Exercise.recall ? _Step.recall : _Step.questions);
  }

  bool get _skim => _exercise == Exercise.skim;
  bool get _tooFast => !_skim && _wpm > fastestReading;
  int get _right => [
    for (final (i, q) in _questions.indexed)
      if (_chosen[i] == q.answers.first) i,
  ].length;
  int get _understanding => (_right * 100 / _questions.length).round();

  Future<void> _check() async {
    final db = ref.read(dbProvider);
    _go(_Step.result);
    if (_tooFast) return;
    await db
        .into(db.speedResults)
        .insert(
          SpeedResultsCompanion.insert(
            source: switch (_exercise) {
              Exercise.test => 'test',
              Exercise.skim => 'skim',
              _ => 'lesson',
            },
            lesson: Value(widget.lesson),
            passage: Value(_passage.id),
            wpm: _wpm,
            understanding: _understanding,
            createdAt: DateTime.now(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    if (_course == null) {
      final course = ref.watch(courseProvider(l.localeName)).value;
      final results = ref.watch(speedResultsProvider).value;
      final sessions = ref.watch(sessionsProvider).value;
      if (course == null || results == null || sessions == null) return Scaffold(appBar: AppBar());
      _prepare(course, results, sessions);
    }
    final guided = _step == _Step.reading && (_exercise == Exercise.guided || _exercise == Exercise.faster);
    return Scaffold(
      appBar: AppBar(title: Text(widget.lesson == null ? l.speedTest : l.exercise)),
      body: SafeArea(
        child: guided
            ? _GuidedText(
                passage: _passage,
                style: _style(context),
                wpm: _exercise == Exercise.faster ? (_ownSpeed * 1.1).round() : _ownSpeed,
                clock: _clock,
                onDone: _finishReading,
              )
            : SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: switch (_step) {
                    _Step.intro => _intro(context),
                    _Step.reading => _reading(context),
                    _Step.recall => _recall(context),
                    _Step.questions => _ask(context),
                    _Step.result => _result(context),
                  },
                ),
              ),
      ),
    );
  }

  TextStyle _style(BuildContext context) {
    final s = ref.read(prefsProvider).reader(0);
    return TextStyle(
      fontFamily: s.serif ? Fonts.book : Fonts.ui,
      fontSize: s.fontSize,
      height: s.lineHeight,
      color: context.colors.onSurface,
    );
  }

  List<Widget> _intro(BuildContext context) {
    final l = context.l;
    final ready = _exercise != Exercise.preview || _preview != null;
    return [
      _Title(_passage.title),
      if (_exercise == Exercise.goal) ...[Text(l.goalQuestion), Text(_passage.questions[2].text, style: context.type.titleMedium)],
      if (_exercise == Exercise.preview) ...[
        Text(l.previewHint),
        for (final p in _passage.paragraphs) Text(_firstSentence(p), style: _style(context)),
        _Choice(question: _passage.main, answers: _previewAnswers, chosen: _preview, onChanged: (a) => setState(() => _preview = a)),
      ],
      Text(l.textLength(_passage.words)),
      FilledButton(onPressed: ready ? _start : null, child: Text(l.startReading)),
    ];
  }

  String? _preview;
  late final _previewAnswers = _passage.main.answers.toList()..shuffle();

  List<Widget> _reading(BuildContext context) {
    final l = context.l;
    final style = _style(context);
    return [
      _Title(_passage.title),
      for (final p in _passage.paragraphs)
        if (_skim)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: _firstSentence(p)),
                TextSpan(
                  text: p.substring(_firstSentence(p).length),
                  style: TextStyle(color: _dimmed(context)),
                ),
              ],
            ),
            style: style,
          )
        else
          Text(p, style: style),
      FilledButton(onPressed: _finishReading, child: Text(_skim ? l.skimDone : l.finishedReading)),
    ];
  }

  /// Still readable, but clearly in the background.
  Color _dimmed(BuildContext context) {
    final text = context.colors.onSurface, back = context.colors.surface;
    for (var by = 0.8; by > 0; by -= 0.05) {
      final c = Color.lerp(text, back, by)!;
      if (contrast(c, back) >= 4.5) return c;
    }
    return text;
  }

  List<Widget> _recall(BuildContext context) => [
    Text(context.l.recallPrompt),
    TextField(minLines: 4, maxLines: 8, decoration: InputDecoration(labelText: context.l.recallField)),
    FilledButton(onPressed: () => _go(_Step.questions), child: Text(context.l.toQuestions)),
  ];

  List<Widget> _ask(BuildContext context) => [
    _Title(context.l.questions),
    for (final (i, q) in _questions.indexed)
      _Choice(question: q, answers: _answers[i], chosen: _chosen[i], onChanged: (a) => setState(() => _chosen[i] = a)),
    FilledButton(onPressed: _chosen.contains(null) ? null : _check, child: Text(context.l.checkAnswers)),
  ];

  List<Widget> _result(BuildContext context) {
    final l = context.l;
    final lessons = _course!.lessons;
    final at = lessons.indexWhere((x) => x.id == widget.lesson);
    final next = at >= 0 && at + 1 < lessons.length ? lessons[at + 1].id : null;
    Widget value(String label, String value) => MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.type.bodySmall),
          Text(value, style: context.type.titleLarge),
        ],
      ),
    );
    final advice = _tooFast
        ? l.resultTooFast
        : _skim
        ? (_right == 1 ? l.skimFound : l.skimMissed)
        : switch (_understanding) {
            >= 80 => l.resultGood,
            >= 60 => l.resultFair,
            _ => l.resultLow,
          };
    return [
      _Title(l.yourResult),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              if (!_skim)
                Wrap(
                  spacing: 32,
                  runSpacing: 12,
                  children: [value(l.speed, l.wpm(_wpm)), value(l.understanding, l.countOf(_right, _questions.length))],
                ),
              Text(advice),
              if (_readBefore && !_tooFast) Text(l.readBefore, style: context.type.bodySmall),
            ],
          ),
        ),
      ),
      for (final (i, q) in _questions.indexed)
        MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              _chosen[i] == q.answers.first
                  ? Icon(Icons.check_circle, color: context.colors.primary, semanticLabel: l.answerRight)
                  : Icon(Icons.cancel_outlined, color: context.colors.secondary, semanticLabel: l.answerWrong),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.text, style: context.type.titleSmall),
                    Text(l.answerWas(q.answers.first), style: context.type.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      if (_tooFast)
        FilledButton(onPressed: _again, child: Text(l.tryAgain))
      else if (next != null)
        FilledButton(onPressed: () => context.pop(next), child: Text(l.nextLesson)),
      TextButton(onPressed: () => context.pop(), child: Text(l.done)),
    ];
  }

  void _again() {
    _clock = ActiveReadingClock(ref.read(monotonicProvider), inactivity: const Duration(minutes: 10));
    _chosen = List.filled(_questions.length, null);
    _go(_Step.intro);
  }
}

String _firstSentence(String paragraph) => paragraph.substring(0, splitSentences(paragraph).first.end);

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(header: true, child: Headline(text));
}

class _Choice extends StatelessWidget {
  const _Choice({required this.question, required this.answers, required this.chosen, required this.onChanged});
  final Question question;
  final List<String> answers;
  final String? chosen;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => RadioGroup<String>(
    groupValue: chosen,
    onChanged: onChanged,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(question.text, style: context.type.titleMedium),
        for (final a in answers) RadioListTile<String>(value: a, title: Text(a), contentPadding: EdgeInsets.zero),
      ],
    ),
  );
}

/// Text in which a mark moves along at a set pace.
class _GuidedText extends StatefulWidget {
  const _GuidedText({required this.passage, required this.style, required this.wpm, required this.clock, required this.onDone});
  final Passage passage;
  final TextStyle style;
  final int wpm;
  final ActiveReadingClock clock;
  final VoidCallback onDone;
  @override
  State<_GuidedText> createState() => _GuidedTextState();
}

class _GuidedTextState extends State<_GuidedText> {
  /// Words that are marked together, per paragraph.
  static const _together = 3;
  late final List<(int, TextSpanRange, int)> _marks = [
    for (final (i, p) in widget.passage.paragraphs.indexed)
      ...() {
        final w = words(p).toList();
        return [
          for (var n = 0; n < w.length; n += _together)
            (i, TextSpanRange(w[n].start, w[math.min(n + _together, w.length) - 1].end), math.min(_together, w.length - n)),
        ];
      }(),
  ];
  late final _keys = [for (final _ in widget.passage.paragraphs) GlobalKey()];
  final _scroll = ScrollController();
  Timer? _timer;
  int _at = 0;
  bool _paused = false;

  bool get _atEnd => _at >= _marks.length;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    if (_paused || _atEnd) return;
    _timer = Timer(Duration(milliseconds: _marks[_at].$3 * 60000 ~/ widget.wpm), () {
      // Wait while the app is in the background.
      if (!widget.clock.isPaused) setState(() => _at++);
      _follow();
      _schedule();
    });
  }

  void _toggle() {
    setState(() => _paused = !_paused);
    _paused ? widget.clock.pause('reader') : widget.clock.resume('reader');
    _schedule();
  }

  /// Keeps the mark in the upper part of the screen.
  void _follow() {
    if (_atEnd || !_scroll.hasClients) return;
    final (p, range, _) = _marks[_at];
    final text = _keys[p].currentContext?.findRenderObject();
    if (text is! RenderParagraph) return;
    final box = text.getBoxesForSelection(TextSelection(baseOffset: range.start, extentOffset: range.end)).firstOrNull;
    if (box == null) return;
    final port = RenderAbstractViewport.of(text);
    final top = port.getOffsetToReveal(text, 0, rect: box.toRect()).offset;
    final place = _scroll.position, y = top - place.pixels;
    if (y >= 0 && y < place.viewportDimension * 0.55) return;
    final to = (top - place.viewportDimension * 0.2).clamp(0.0, place.maxScrollExtent);
    if ((to - place.pixels).abs() < 1) return;
    context.reducedMotion
        ? _scroll.jumpTo(to)
        : unawaited(_scroll.animateTo(to, duration: const Duration(milliseconds: 300), curve: Curves.easeOut));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final mark = _atEnd ? null : _marks[_at];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                _Title(widget.passage.title),
                for (final (i, p) in widget.passage.paragraphs.indexed)
                  RichText(
                    key: _keys[i],
                    textScaler: MediaQuery.textScalerOf(context),
                    text: TextSpan(
                      style: widget.style,
                      children: mark?.$1 != i
                          ? [TextSpan(text: p)]
                          : [
                              TextSpan(text: p.substring(0, mark!.$2.start)),
                              TextSpan(
                                text: p.substring(mark.$2.start, mark.$2.end),
                                style: TextStyle(backgroundColor: context.colors.primaryContainer),
                              ),
                              TextSpan(text: p.substring(mark.$2.end)),
                            ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            spacing: 12,
            children: [
              IconButton.filledTonal(
                tooltip: _paused ? l.resume : l.pause,
                onPressed: _atEnd ? null : _toggle,
                icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
              ),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    widget.clock.resume('reader');
                    widget.onDone();
                  },
                  child: Text(l.finishedReading),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
