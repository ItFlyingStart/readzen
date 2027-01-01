import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../core/database/database.dart' hide Sprint;
import '../../core/settings/focus_settings.dart';
import '../../core/settings/prefs.dart';
import '../../core/text/blocks.dart';
import '../../core/text/segmentation.dart';
import '../alert/sprint.dart';
import '../goals/active_reading_clock.dart';
import '../goals/goal_rules.dart';
import '../goals/reading_tracker.dart';
import '../zen/break_reminder.dart';
import 'chapter_layout.dart';

enum ReadingMode { zen, alert, training }

enum ReaderNotice { paceDone, sprintDone, breakDue, checkpoint, chapterEnd }

/// What is highlighted, in canonical chapter offsets. Changing this only
/// repaints; it never lays out text.
@immutable
class ReaderMarks {
  const ReaderMarks({this.lens, this.sentence, this.word});
  final int? lens;
  final TextSpanRange? sentence;
  final TextSpanRange? word;
}

/// One round of pace training: the lens moves at [wpm] for [target].
class PaceRound {
  PaceRound(this.wpm, this.target);
  final int wpm;
  final Duration target;
  Duration elapsed = Duration.zero;
  Duration get remaining => elapsed < target ? target - elapsed : Duration.zero;
}

class OpenChapter {
  OpenChapter(Chapter row)
    : index = row.ordinal,
      text = row.content,
      blocks = decodeBlocks(row.blocks),
      starts = wordStarts(row.content),
      sentences = splitSentences(row.content);
  final int index;
  final String text;
  final List<TextBlock> blocks;
  final List<int> starts;
  final List<TextSpanRange> sentences;

  /// What to skip when skimming: all but the first sentence, by paragraph start.
  late final Map<int, TextSpanRange> skipped = {
    for (final b in blocks)
      if (b.type == BlockType.paragraph || b.type == BlockType.quote || b.type == BlockType.listItem)
        if (sentences.where((s) => s.end > b.start).firstOrNull case final first? when first.end < b.end)
          b.start: TextSpanRange(first.end, b.end),
  };
}

/// Runs one open book: position, lens, active time, goals, sprint and prompts.
class ReaderController extends ChangeNotifier {
  ReaderController({required this.db, required this.prefs, required this.putPref, DateTime Function()? now, ActiveReadingClock? clock})
    : now = now ?? DateTime.now,
      clock = clock ?? ActiveReadingClock.system() {
    tracker = ReadingTracker(activeTime: () => this.clock.elapsed, onRead: _onRead);
  }

  final AppDatabase db;
  final Prefs Function() prefs;
  final Future<void> Function(String key, Object? value) putPref;
  final DateTime Function() now;
  final ActiveReadingClock clock;
  late final ReadingTracker tracker;

  late Book book;
  late List<({String? title, int words})> chapters;
  OpenChapter? chapter;

  /// Reading position in the open chapter.
  int offset = 0;
  ReadingMode mode = ReadingMode.zen;
  Sprint sprint = Sprint();
  final checkpoints = CheckpointScheduler(0);
  final reminder = BreakReminder(enabled: false, interval: const Duration(minutes: 20));
  final _notices = <ReaderNotice>{};
  ReaderNotice? get notice => ReaderNotice.values.where(_notices.contains).firstOrNull;

  final marks = ValueNotifier(const ReaderMarks());

  /// Text picked by a long press, for copying, marking or looking up.
  final selection = ValueNotifier<TextSpanRange?>(null);

  /// What a search led to, until the page is touched.
  final found = ValueNotifier<TextSpanRange?>(null);

  /// Marked text of the whole book.
  final highlights = ValueNotifier<List<Highlight>>(const []);
  StreamSubscription<List<Highlight>>? _highlightChanges;

  /// Where the reader was before following a link or opening a far place.
  (int, int)? _from;
  int _wordsSinceJump = 0;

  /// Ticks once per second for timers, so the page itself is not rebuilt.
  final ticker = ValueNotifier(0);

  /// The lens is moving by itself.
  bool autoAdvance = false;

  /// A finger is on the page, so nothing may move under it.
  bool holding = false;
  bool _continueAuto = false;

  /// Pace training in progress. Its time only runs while the lens moves.
  PaceRound? pace;

  /// Only the first sentences stand out, and nothing counts as read.
  bool skimming = false;

  /// The reading place, kept while skimming.
  (int, int)? _skimFrom;
  bool saveFailed = false;
  bool lensOn = true;
  int sessionWords = 0;

  /// This chapter and those next to it, ready to be shown.
  List<OpenChapter> _near = const [];
  OpenChapter? near(int index) => _near.where((c) => c.index == index).firstOrNull;

  ChapterLayout? layout;

  /// Set by the view; shows the next (1) or previous (-1) page.
  void Function(int direction)? turnPage;

  /// Set by the view; shows the page with this line.
  void Function(int line)? reveal;

  Timer? _timer;
  Timer? _auto;
  Duration _lastTotal = Duration.zero;
  Duration _unsavedTime = Duration.zero;
  Duration _sessionTime = Duration.zero;
  Duration _lastTouch = Duration.zero;
  int? _sessionId;
  int _sessionStartWords = 0;
  DateTime? _sessionStart;
  Future<void> _writes = Future.value();
  bool _disposed = false;

  FocusSettings get focus => prefs().focus(book.id);

  Future<bool> load(int bookId) async {
    final found = await (db.select(db.books)..where((b) => b.id.equals(bookId))).getSingleOrNull();
    if (found == null) return false;
    book = found;
    mode = ReadingMode.values.asNameMap()[book.mode] ?? ReadingMode.zen;
    lensOn = focus.on;
    final c = db.chapters;
    final rows =
        await (db.selectOnly(c)
              ..addColumns([c.title, c.wordCount])
              ..where(c.bookId.equals(bookId))
              ..orderBy([OrderingTerm(expression: c.ordinal)]))
            .get();
    chapters = [for (final r in rows) (title: r.read(c.title), words: r.read(c.wordCount)!)];
    final position = await (db.select(db.readingPositions)..where((p) => p.bookId.equals(bookId))).getSingleOrNull();
    final saved = prefs().values['sprint:$bookId'];
    if (saved is Map) sprint = Sprint.restore(saved.cast<String, dynamic>());
    applyPrefs();
    await _open(position?.chapter ?? 0, position?.textOffset ?? 0);
    if (_disposed) return false;
    _highlightChanges = (db.select(db.highlights)..where((h) => h.bookId.equals(bookId))).watch().listen((rows) => highlights.value = rows);
    clock.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    _enqueue(_savePosition);
    return true;
  }

  /// Picks up changed settings.
  void applyPrefs() {
    final p = prefs();
    checkpoints.interval = mode == ReadingMode.zen ? 0 : p.checkpointWords;
    reminder
      ..enabled = p.breakReminders
      ..interval = Duration(minutes: p.breakMinutes);
    final lens = focus.on && !skimming;
    if (chapter != null && lens != lensOn) _setLens(lens);
  }

  Future<void> _open(int index, int at) async {
    final i = index.clamp(0, chapters.length - 1);
    final next = near(i) ?? OpenChapter(await _row(i));
    if (_disposed) return;
    _near = [
      for (final c in {..._near, next})
        if ((c.index - i).abs() <= 1) c,
    ];
    layout = null;
    selection.value = found.value = null;
    _notices.remove(ReaderNotice.chapterEnd);
    chapter = next;
    offset = at.clamp(0, chapter!.text.length);
    tracker.openChapter(chapter!.starts);
    marks.value = ReaderMarks(lens: lensOn ? offset : null);
    notifyListeners();
    unawaited(_loadNear());
  }

  Future<Chapter> _row(int index) => (db.select(db.chapters)..where((c) => c.bookId.equals(book.id) & c.ordinal.equals(index))).getSingle();

  /// Reads the chapters around this one, so that turning to them shows no gap.
  Future<void> _loadNear() async {
    final at = chapter!.index;
    for (final i in [at + 1, at - 1]) {
      if (i < 0 || i >= chapters.length || near(i) != null) continue;
      final Chapter row;
      try {
        row = await _row(i);
      } catch (_) {
        return; // opening the chapter itself will try again
      }
      if (_disposed || chapter!.index != at) return;
      if (near(i) == null) _near = [..._near, OpenChapter(row)];
      notifyListeners();
    }
  }

  /// Opens a place chosen by the user. Text in between is not counted.
  ///
  /// With [remember], [goBack] returns to the place that is left.
  Future<void> goTo(int index, int at, {bool remember = false}) async {
    stopAuto();
    final here = (chapter!.index, offset);
    if (remember && _from == null && here != (0, 0)) _from = here;
    _wordsSinceJump = 0;
    if (chapter?.index == index && layout != null) {
      final line = layout!.lineAtOffset(at);
      if (line >= 0) select(line, jump: true);
      return;
    }
    await _open(index, at);
    _enqueue(_savePosition);
  }

  bool get canReturn => _from != null;
  int get returnChapter => _from!.$1;

  Future<void> goBack() async {
    final to = _from;
    forgetReturn();
    if (to != null) await goTo(to.$1, to.$2);
  }

  /// The reader stays here.
  void forgetReturn() {
    if (_from == null) return;
    _from = null;
    notifyListeners();
  }

  /// Whether the book names any of its chapters.
  late final named = chapters.any((c) => c.title != null);

  /// The chapter in the contents that part [index] belongs to; null before the first.
  int? entryOf(int index) {
    for (var i = index; i >= 0; i--) {
      if (chapters[i].title != null || !named) return i;
    }
    return null;
  }

  bool get hasNext => chapter!.index + 1 < chapters.length;

  /// Finishes this chapter and opens the next. [page] is the text on screen.
  Future<void> nextChapter({TextSpanRange? page}) async {
    tracker.finish(clock.isPaused ? null : page);
    _from = null;
    if (hasNext) {
      await goTo(chapter!.index + 1, 0);
    } else {
      offset = chapter!.text.length;
      await flush();
      notifyListeners();
    }
  }

  Future<void> previousChapter() async {
    if (chapter!.index > 0) await goTo(chapter!.index - 1, 0);
  }

  int get wordsLeftInChapter => wordsInRange(chapter!.starts, offset, chapter!.text.length);

  double get progress {
    final total = chapters.fold(0, (a, c) => a + c.words);
    if (total == 0) return 0;
    final before = chapters.take(chapter!.index).fold(0, (a, c) => a + c.words);
    return (before + wordsInRange(chapter!.starts, 0, offset)) / total;
  }

  // --- Lens ---------------------------------------------------------------

  int get lensLine => layout?.lineAtOffset(offset) ?? -1;

  void _setLens(bool on) {
    lensOn = on;
    if (!on) stopAuto();
    final line = lensLine;
    if (on && line >= 0) tracker.lensAt(layout!.lines[line].range, sequential: false);
    marks.value = ReaderMarks(lens: on ? offset : null, sentence: marks.value.sentence, word: marks.value.word);
    notifyListeners();
  }

  /// Line numbers changed, for example after rotating.
  void layoutChanged() {
    notifyListeners();
    if (!_continueAuto) return;
    _continueAuto = false;
    startAuto();
  }

  /// Called by the view after laying the chapter out for a new size.
  void attach(ChapterLayout l) {
    layout = l;
    final line = lensLine;
    if (lensOn && line >= 0) tracker.lensAt(l.lines[line].range, sequential: false);
  }

  bool move(int delta) {
    final l = layout;
    if (l == null) return false;
    final to = lensLine + delta;
    if (to < 0 || to >= l.lines.length) return false;
    select(to);
    return true;
  }

  void select(int line, {bool jump = false}) {
    final l = layout;
    if (l == null || line < 0 || line >= l.lines.length) return;
    final from = lensLine;
    offset = l.lines[line].start;
    if (lensOn) {
      final count = focus.count;
      if (!jump && line > from && line <= from + count) {
        // Moving on within the lens, or to just below it, passes every line.
        final end = math.min(from + count, l.lines.length) - 1;
        final slack = math.max(40, wordsInRange(chapter!.starts, l.lines[from].start, l.lines[end].end));
        for (var i = from + 1; i <= line; i++) {
          tracker.lensAt(l.lines[i].range, sequential: true, slack: slack);
        }
      } else {
        tracker.lensAt(l.lines[line].range, sequential: false);
      }
      marks.value = ReaderMarks(lens: offset, sentence: marks.value.sentence, word: marks.value.word);
    }
    _notices.remove(ReaderNotice.chapterEnd);
    reveal?.call(line);
    if (autoAdvance) _scheduleAuto();
    notifyListeners();
  }

  /// The reader turned from the page with [left] to the one with [shown]. Either
  /// is null when there are only pictures. [place] is where the page starts.
  void onTurned(TextSpanRange? left, TextSpanRange? shown, int place) {
    if (marks.value.sentence != null) return; // speech keeps its own place
    if (!clock.isPaused) {
      if (left != null) tracker.visible(left);
      if (shown != null) tracker.visible(shown);
    }
    offset = place;
    _notices.remove(ReaderNotice.chapterEnd);
    marks.value = ReaderMarks(lens: lensOn ? offset : null);
  }

  /// Without the lens, the time for the page starts when it is shown.
  void onShown(TextSpanRange range) {
    if (!lensOn && !clock.isPaused) tracker.visible(range);
  }

  void toggleAuto() => autoAdvance ? stopAuto() : startAuto();

  void startAuto() {
    if (autoAdvance || !lensOn || lensLine < 0 || clock.isPaused) return;
    if (_notices.remove(ReaderNotice.paceDone)) pace = null;
    autoAdvance = true;
    touch();
    _scheduleAuto();
    notifyListeners();
  }

  void stopAuto() {
    _auto?.cancel();
    if (!autoAdvance) return;
    autoAdvance = false;
    notifyListeners();
  }

  void _scheduleAuto() {
    _auto?.cancel();
    final line = lensLine;
    if (line < 0) return stopAuto();
    final r = layout!.lines[line].range;
    final round = pace;
    final settings = round == null ? focus : focus.change('wpm', round.wpm).change('sentencePause', false);
    _auto = Timer(dwell(wordsInRange(chapter!.starts, r.start, r.end), settings, sentenceEnd: _endsSentence(r)), _advance);
  }

  bool _endsSentence(TextSpanRange r) => chapter!.sentences.any((s) => s.end > r.start && s.end <= r.end);

  void _advance() {
    if (holding) {
      _auto = Timer(const Duration(milliseconds: 400), _advance);
      return;
    }
    // Do not keep running for a reader who has put the phone down.
    if (clock.elapsed - _lastTouch > const Duration(minutes: 10)) return stopAuto();
    clock.activity();
    if (pace case final round? when round.remaining == Duration.zero) {
      // Not in the middle of a sentence, unless it goes on for very long.
      final late = round.elapsed - round.target > const Duration(seconds: 20);
      if (late || _endsSentence(layout!.lines[lensLine].range)) return _finishPace();
    }
    if (move(1)) return;
    stopAuto();
    if (pace case final round? when !hasNext) {
      // The book is finished. A few lines are too little to judge.
      if (round.elapsed >= const Duration(seconds: 30)) return _finishPace();
      pace = null;
    }
    if (hasNext && focus.askNextChapter) _notices.add(ReaderNotice.chapterEnd);
    notifyListeners();
  }

  /// Opens the next chapter and keeps the lens moving there.
  Future<void> continueAuto() async {
    await nextChapter();
    layout == null ? _continueAuto = true : startAuto();
  }

  // --- Pace training and skimming -----------------------------------------

  void startPace(int wpm, Duration target) {
    stopSkimming();
    stopAuto();
    _notices.remove(ReaderNotice.paceDone);
    pace = PaceRound(wpm, target);
    startAuto();
    notifyListeners();
  }

  void _finishPace() {
    stopAuto();
    _notices.add(ReaderNotice.paceDone);
    notifyListeners();
  }

  /// Ends the round. Without the reader's judgement it is not recorded.
  Future<void> endPace([int? understanding]) async {
    final round = pace;
    pace = null;
    stopAuto();
    _notices.remove(ReaderNotice.paceDone);
    notifyListeners();
    if (round == null || understanding == null) return;
    await db
        .into(db.speedResults)
        .insert(
          SpeedResultsCompanion.insert(
            source: 'pace',
            bookId: Value(book.id),
            wpm: round.wpm,
            understanding: understanding,
            createdAt: now(),
          ),
        );
  }

  void startSkimming() {
    if (skimming) return;
    stopAuto();
    pace = null;
    _notices.remove(ReaderNotice.paceDone);
    tick();
    unawaited(flush());
    _skimFrom = (chapter!.index, offset);
    skimming = true;
    clock.pause('skimming'); // no time, no words
    tracker.openChapter(chapter!.starts);
    applyPrefs();
    notifyListeners();
  }

  /// Reading goes on here, with a way back to where it stopped.
  void stopSkimming() {
    if (!skimming) return;
    skimming = false;
    clock.resume('skimming');
    tracker.openChapter(chapter!.starts);
    _from = _skimFrom == (chapter!.index, offset) ? null : _skimFrom;
    _wordsSinceJump = 0;
    _skimFrom = null;
    applyPrefs();
    _enqueue(_savePosition);
    notifyListeners();
  }

  /// Any interaction with the page.
  void touch() {
    clock.activity();
    _lastTouch = clock.elapsed;
  }

  // --- Speech -------------------------------------------------------------

  /// Follows speech by word when the voice reports words, otherwise by sentence.
  void onSpeech(TextSpanRange? sentence, TextSpanRange? word) {
    if (_disposed) return;
    final l = layout;
    if (sentence != null) {
      final started = sentence != marks.value.sentence;
      if (started) stopAuto();
      final at = word?.start ?? sentence.start;
      final line = l?.lineAtOffset(at) ?? -1;
      if (prefs().followSpeech && line >= 0 && (started || line != lensLine)) {
        offset = at;
        // Listening is not reading: moving with speech earns no words.
        tracker.lensAt(l!.lines[line].range, sequential: false);
        reveal?.call(line);
        notifyListeners();
      }
    }
    marks.value = ReaderMarks(lens: lensOn ? offset : null, sentence: sentence, word: word);
  }

  // --- Accounting ---------------------------------------------------------

  void _onRead(TextSpanRange range, int words) {
    final c = chapter!;
    final date = localDate(now());
    sessionWords += words;
    // Reading on means staying here.
    if (_from != null && (_wordsSinceJump += words) >= 250) forgetReturn();
    if (sprint.advance(words: words)) _finishSprint();
    final ended = c.sentences.any((s) => s.end > range.start && s.end <= range.end);
    if (pace == null && checkpoints.onRead(words, sentenceEnded: ended)) {
      stopAuto();
      _notices.add(ReaderNotice.checkpoint);
      notifyListeners();
    }
    _enqueue(() => db.recordRange(bookId: book.id, chapter: c.index, date: date, range: range, starts: c.starts));
  }

  void tick() {
    final total = clock.elapsed;
    final delta = total - _lastTotal;
    _lastTotal = total;
    _unsavedTime += delta;
    if (autoAdvance) pace?.elapsed += delta;
    if (sprint.advance(time: delta)) _finishSprint();
    if (reminder.onActive(total)) {
      _notices.add(ReaderNotice.breakDue);
      notifyListeners();
    }
    ticker.value++;
    // Save soon after moving, because Android may end the app without warning.
    if (_savedAt != (chapter?.index, offset) || ticker.value % 10 == 0) unawaited(flush());
  }

  void _finishSprint() {
    stopAuto();
    _notices.add(ReaderNotice.sprintDone);
    _saveSprint(completed: true);
    notifyListeners();
  }

  void closeNotice(ReaderNotice n) {
    _notices.remove(n);
    if (n == ReaderNotice.checkpoint) checkpoints.close();
    notifyListeners();
  }

  void startSprint({Duration? time, int? words}) {
    _notices.remove(ReaderNotice.sprintDone);
    sprint = Sprint()..start(time: time, words: words);
    _persistSprint();
    notifyListeners();
  }

  void pauseSprint() {
    sprint.pause();
    _persistSprint();
    notifyListeners();
  }

  void resumeSprint() {
    sprint.resume();
    touch();
    notifyListeners();
  }

  void stopSprint() {
    if (sprint.isOpen) _saveSprint(completed: false);
    sprint.stop();
    notifyListeners();
  }

  void _persistSprint() => _enqueue(() => putPref('sprint:${book.id}', sprint.isOpen ? sprint.toJson() : null));

  void _saveSprint({required bool completed}) {
    final s = sprint;
    final row = SprintsCompanion.insert(
      bookId: Value(book.id),
      endedAt: now(),
      activeSeconds: s.elapsed.inSeconds,
      estimatedWords: s.words,
      completed: completed,
    );
    _enqueue(() async {
      if (s.elapsed.inSeconds > 0) await db.into(db.sprints).insert(row);
      await putPref('sprint:${book.id}', null);
    });
  }

  Future<void> setMode(ReadingMode m) async {
    if (m == mode) return;
    await flush();
    _sessionId = null; // a new session, so statistics know the mode
    _sessionTime = Duration.zero;
    _sessionStartWords = sessionWords;
    _sessionStart = null;
    mode = m;
    applyPrefs();
    if (m == ReadingMode.zen) _notices.remove(ReaderNotice.checkpoint);
    _enqueue(() => (db.update(db.books)..where((b) => b.id.equals(book.id))).write(BooksCompanion(mode: Value(m.name))));
    notifyListeners();
  }

  /// Stops time, lens and sprint. Only the time resumes by itself.
  void suspend(Object reason) {
    tick();
    clock.pause(reason);
    stopAuto();
    if (sprint.state == SprintState.running && reason != 'sheet') sprint.pause();
    unawaited(flush());
    notifyListeners();
  }

  void unsuspend(Object reason) {
    clock.resume(reason);
    // Text left on screen during the pause was not being read.
    final line = lensLine;
    if (lensOn && line >= 0) tracker.lensAt(layout!.lines[line].range, sequential: false);
    notifyListeners();
  }

  void _enqueue(Future<void> Function() write) {
    _writes = _writes.then((_) async {
      try {
        await write();
        saveFailed = false;
      } catch (_) {
        saveFailed = true;
      }
    });
  }

  /// Skimming ahead does not move the place where reading stopped.
  Future<void> _savePosition() async {
    if (!skimming) await db.savePosition(book.id, chapter!.index, offset, progress, now());
  }

  (int?, int)? _savedAt;

  /// Saves the position and any time not yet stored.
  Future<void> flush() {
    if (chapter == null) return _writes;
    _savedAt = (chapter!.index, offset);
    final seconds = _unsavedTime.inSeconds;
    _unsavedTime -= Duration(seconds: seconds);
    _sessionTime += Duration(seconds: seconds);
    final at = now();
    _sessionStart ??= at.subtract(Duration(seconds: seconds));
    final started = _sessionStart!, active = _sessionTime.inSeconds, words = sessionWords - _sessionStartWords;
    final sessionMode = mode.name;
    final newSession = _sessionId == null;
    if (active > 0) _sessionId ??= -1;
    _enqueue(_savePosition);
    if (active > 0) {
      _enqueue(() async {
        if (seconds > 0) await db.addDaily(localDate(at), seconds: seconds);
        if (newSession || _sessionId == -1) {
          _sessionId = await db
              .into(db.readingSessions)
              .insert(
                ReadingSessionsCompanion.insert(
                  bookId: Value(book.id),
                  mode: sessionMode,
                  startedAt: started,
                  endedAt: at,
                  activeSeconds: Value(active),
                  estimatedWords: Value(words),
                ),
              );
        } else {
          await (db.update(db.readingSessions)..where((s) => s.id.equals(_sessionId!))).write(
            ReadingSessionsCompanion(endedAt: Value(at), activeSeconds: Value(active), estimatedWords: Value(words)),
          );
        }
      });
    }
    if (sprint.isOpen) _persistSprint();
    return _writes;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _auto?.cancel();
    unawaited(_highlightChanges?.cancel());
    if (chapter != null) {
      tick();
      unawaited(flush());
    }
    _disposed = true;
    marks.dispose();
    selection.dispose();
    found.dispose();
    highlights.dispose();
    ticker.dispose();
    super.dispose();
  }
}
