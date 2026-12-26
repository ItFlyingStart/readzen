import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../core/database/database.dart' hide Sprint;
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

enum ReaderNotice { sprintDone, breakDue, checkpoint }

/// What is highlighted, in canonical chapter offsets. Changing this only
/// repaints; it never lays out text.
@immutable
class ReaderMarks {
  const ReaderMarks({this.lens, this.sentence, this.word});
  final int? lens;
  final TextSpanRange? sentence;
  final TextSpanRange? word;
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
}

/// Runs one open book: position, lens, active time, goals, sprint and prompts.
class ReaderController extends ChangeNotifier {
  ReaderController({
    required this.db,
    required this.prefs,
    required this.putPref,
    DateTime Function()? now,
    ActiveReadingClock? clock,
  }) : now = now ?? DateTime.now,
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

  /// Ticks once per second for timers, so the page itself is not rebuilt.
  final ticker = ValueNotifier(0);
  bool autoAdvance = false;
  bool saveFailed = false;
  bool lensOn = true;
  int sessionWords = 0;

  ChapterLayout? layout;

  /// Set by the view; scrolls a line into comfortable view.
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

  Future<bool> load(int bookId) async {
    final found = await (db.select(db.books)..where((b) => b.id.equals(bookId))).getSingleOrNull();
    if (found == null) return false;
    book = found;
    mode = ReadingMode.values.asNameMap()[book.mode] ?? ReadingMode.zen;
    lensOn = prefs().reader(bookId).lens;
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
  }

  Future<void> _open(int index, int at) async {
    final i = index.clamp(0, chapters.length - 1);
    final row = await (db.select(db.chapters)..where((c) => c.bookId.equals(book.id) & c.ordinal.equals(i))).getSingle();
    if (_disposed) return;
    layout = null;
    chapter = OpenChapter(row);
    offset = at.clamp(0, chapter!.text.length);
    tracker.openChapter(chapter!.starts);
    marks.value = ReaderMarks(lens: lensOn ? offset : null);
    notifyListeners();
  }

  /// Opens a place chosen by the user. Text in between is not counted.
  Future<void> goTo(int index, int at) async {
    stopAuto();
    if (chapter?.index == index && layout != null) {
      final line = layout!.lineAtOffset(at);
      if (line >= 0) select(line, jump: true);
      return;
    }
    await _open(index, at);
    _enqueue(_savePosition);
  }

  bool get hasNext => chapter!.index + 1 < chapters.length;

  /// Finishes this chapter and opens the next.
  Future<void> nextChapter() async {
    tracker.finish();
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

  double get progress {
    final total = chapters.fold(0, (a, c) => a + c.words);
    if (total == 0) return 0;
    final before = chapters.take(chapter!.index).fold(0, (a, c) => a + c.words);
    return (before + wordsInRange(chapter!.starts, 0, offset)) / total;
  }

  // --- Lens ---------------------------------------------------------------

  int get lensLine => layout?.lineAtOffset(offset) ?? -1;

  void setLens(bool on) {
    lensOn = on;
    if (!on) stopAuto();
    final line = lensLine;
    if (on && line >= 0) tracker.lensAt(layout!.lines[line].range, sequential: false);
    marks.value = ReaderMarks(lens: on ? offset : null, sentence: marks.value.sentence, word: marks.value.word);
    notifyListeners();
  }

  /// Line numbers changed, for example after rotating.
  void layoutChanged() => notifyListeners();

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
      tracker.lensAt(l.lines[line].range, sequential: !jump && line == from + 1);
      marks.value = ReaderMarks(lens: offset, sentence: marks.value.sentence, word: marks.value.word);
    }
    reveal?.call(line);
    if (autoAdvance) _scheduleAuto();
    notifyListeners();
  }

  /// Free reading: [range] is the text completely on screen.
  void onVisible(TextSpanRange range) {
    if (lensOn || clock.isPaused) return;
    tracker.visible(range);
    offset = range.start;
  }

  void toggleAuto() {
    if (autoAdvance) return stopAuto();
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
    final words = wordsInRange(chapter!.starts, r.start, r.end);
    final wpm = prefs().reader(book.id).wpm;
    _auto = Timer(Duration(milliseconds: (words * 60000 / wpm).round().clamp(400, 60000)), () {
      // Do not keep running for a reader who has put the phone down.
      if (clock.elapsed - _lastTouch > const Duration(minutes: 10)) return stopAuto();
      clock.activity();
      if (!move(1)) stopAuto();
    });
  }

  /// Any interaction with the page.
  void touch() {
    clock.activity();
    _lastTouch = clock.elapsed;
  }

  // --- Speech -------------------------------------------------------------

  void onSpeech(TextSpanRange? sentence, TextSpanRange? word) {
    if (_disposed) return;
    if (sentence != null && sentence != marks.value.sentence) {
      stopAuto();
      final l = layout;
      final line = l?.lineAtOffset(sentence.start) ?? -1;
      if (prefs().followSpeech && line >= 0) {
        offset = sentence.start;
        // Listening is not reading: moving with speech earns no words.
        tracker.lensAt(l!.lines[line].range, sequential: false);
        reveal?.call(line);
      }
    }
    marks.value = ReaderMarks(lens: lensOn ? offset : null, sentence: sentence, word: word);
  }

  // --- Accounting ---------------------------------------------------------

  void _onRead(TextSpanRange range, int words) {
    final c = chapter!;
    final date = localDate(now());
    sessionWords += words;
    if (sprint.advance(words: words)) _finishSprint();
    final ended = c.sentences.any((s) => s.end > range.start && s.end <= range.end);
    if (checkpoints.onRead(words, sentenceEnded: ended)) {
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

  Future<void> _savePosition() => db.savePosition(book.id, chapter!.index, offset, progress, now());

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
    if (chapter != null) {
      tick();
      unawaited(flush());
    }
    _disposed = true;
    marks.dispose();
    ticker.dispose();
    super.dispose();
  }
}
