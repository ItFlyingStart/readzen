import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/database/database.dart' hide Sprint;
import 'package:readzen/core/settings/prefs.dart';
import 'package:readzen/core/storage.dart';
import 'package:readzen/core/text/segmentation.dart';
import 'package:readzen/features/alert/sprint.dart';
import 'package:readzen/features/goals/active_reading_clock.dart';
import 'package:readzen/features/library/book_repository.dart';
import 'package:readzen/features/reader/chapter_layout.dart';
import 'package:readzen/features/reader/reader_controller.dart';

import '../epub_fixture.dart';
import '../fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late Directory dir;
  late Duration mono;
  late DateTime wall;
  late Map<String, Object?> prefs;
  late int bookId;

  ReaderController make() => ReaderController(
    db: db,
    prefs: () => Prefs(prefs),
    putPref: (k, v) async => v == null ? prefs.remove(k) : prefs[k] = v,
    now: () => wall,
    clock: ActiveReadingClock(() => mono),
  );
  Future<ReaderController> open({double width = 390}) async {
    final c = make();
    expect(await c.load(bookId), isTrue);
    lay(c, width);
    return c;
  }

  void pass(ReaderController c, int seconds) {
    mono += Duration(seconds: seconds);
    wall = wall.add(Duration(seconds: seconds));
    c.tick();
  }

  void read(ReaderController c, int lines, {int seconds = 4}) {
    for (var i = 0; i < lines; i++) {
      pass(c, seconds);
      c
        ..touch()
        ..move(1);
    }
  }

  setUp(() async {
    db = memoryDb();
    dir = await Directory.systemTemp.createTemp('readzen_rc');
    mono = Duration.zero;
    wall = DateTime(2026, 3, 1, 12);
    prefs = {};
    final storage = AppStorage(dir);
    await storage.prepare();
    bookId = (await BookRepository(db, storage).import(
      'a.epub',
      Stream.value(buildEpub([for (var i = 0; i < 2; i++) '<p>${'Every step was an opportunity to learn something new. ' * 60}</p>'])),
    )).bookId;
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('counts lines read, saves the place and restores it after a restart', () async {
    final c = await open();
    read(c, 10);
    expect(c.sessionWords, greaterThan(20));
    final at = c.offset;
    await c.flush();
    c.dispose();
    final again = await open(width: 800);
    final line = again.layout!.lines[again.lensLine];
    expect(at >= line.start && at < line.end, isTrue);
    final day = (await db.watchDays().first)['2026-03-01']!;
    expect(day.activeSeconds, 40);
    expect(day.words, c.sessionWords);
    again.dispose();
  });

  test('a move is saved within a second, without closing the book', () async {
    final c = await open();
    pass(c, 1);
    for (var i = 0; i < 3; i++) {
      c.move(1);
    }
    pass(c, 1);
    await pumpEventQueue();
    expect((await db.select(db.readingPositions).getSingle()).textOffset, c.offset);
    c.dispose();
  });

  test('rereading does not raise the daily count, jumping counts nothing', () async {
    final c = await open();
    read(c, 5);
    await c.flush();
    final before = (await db.watchDays().first)['2026-03-01']!.words;
    await c.goTo(0, 0);
    read(c, 5);
    await c.flush();
    expect((await db.watchDays().first)['2026-03-01']!.words, before);
    pass(c, 5);
    await c.goTo(0, 2000);
    await c.flush();
    expect((await db.watchDays().first)['2026-03-01']!.words, before);
    c.dispose();
  });

  test('time in the background, on a break or in a sheet is excluded', () async {
    final c = await open();
    pass(c, 10);
    for (final reason in ['background', 'break', 'sheet']) {
      c.suspend(reason);
      pass(c, 500);
      c.unsuspend(reason);
    }
    pass(c, 5);
    await c.flush();
    expect((await db.watchDays().first)['2026-03-01']!.activeSeconds, 15);
    c.dispose();
  });

  test('reading over midnight is split between days', () async {
    wall = DateTime(2026, 3, 1, 23, 59, 50);
    final c = await open();
    read(c, 2);
    await c.flush();
    read(c, 5);
    await c.flush();
    final days = await db.watchDays().first;
    expect(days['2026-03-01']!.words, greaterThan(0));
    expect(days['2026-03-02']!.words, greaterThan(0));
    c.dispose();
  });

  test('switching mode keeps the place and starts a separate session', () async {
    final c = await open();
    read(c, 5);
    final at = c.offset, words = c.sessionWords;
    await c.setMode(ReadingMode.alert);
    expect((c.offset, c.sessionWords), (at, words));
    read(c, 5);
    await c.flush();
    final sessions = await db.select(db.readingSessions).get();
    expect([for (final s in sessions) s.mode], ['zen', 'alert']);
    expect(sessions.fold(0, (a, s) => a + s.estimatedWords), c.sessionWords);
    c.dispose();
  });

  test('a sprint pauses in the background and waits for the user', () async {
    final c = await open();
    c.startSprint(time: const Duration(minutes: 5));
    pass(c, 60);
    c.suspend('background');
    pass(c, 600);
    c.unsuspend('background');
    expect(c.sprint.state, SprintState.paused);
    pass(c, 60);
    expect(c.sprint.elapsed.inSeconds, 60);
    await c.flush();
    c.dispose();
    final again = await open();
    expect((again.sprint.state, again.sprint.elapsed.inSeconds), (SprintState.paused, 60));
    again.resumeSprint();
    for (var i = 0; i < 4; i++) {
      pass(again, 60);
      again.touch();
    }
    expect(again.notice, ReaderNotice.sprintDone);
    await again.flush();
    expect(prefs.keys.where((k) => k.startsWith('sprint')), isEmpty);
    again.dispose();
  });

  test('checkpoints appear only outside Zen mode', () async {
    prefs['checkpointWords'] = 20;
    final c = await open();
    read(c, 12);
    expect(c.notice, isNull);
    await c.setMode(ReadingMode.training);
    read(c, 12);
    expect(c.notice, ReaderNotice.checkpoint);
    c.closeNotice(ReaderNotice.checkpoint);
    expect(c.notice, isNull);
    c.dispose();
  });

  test('moving on by a whole window counts all its lines, further jumps do not', () async {
    final c = await open();
    final lines = c.layout!.lines;
    pass(c, 12);
    c.select(3);
    expect(c.sessionWords, wordsInRange(c.chapter!.starts, 0, lines[3].start));
    final words = c.sessionWords;
    pass(c, 12);
    c.select(12);
    expect(c.sessionWords, words);
    c.dispose();
  });

  test('finishing the last chapter completes the book', () async {
    final c = await open();
    await c.nextChapter();
    expect(c.chapter!.index, 1);
    lay(c, 390);
    await c.nextChapter();
    expect(c.progress, 1);
    await c.flush();
    expect((await db.select(db.books).getSingle()).progress, 1);
    c.dispose();
  });
}

void lay(ReaderController c, double width) =>
    c.attach(ChapterLayout(text: c.chapter!.text, source: c.chapter!.blocks, width: width, typography: const ReaderTypography()));
