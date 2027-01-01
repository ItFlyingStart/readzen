import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/features/course/course.dart';
import 'package:readzen/features/reader/reader_controller.dart';
import 'package:readzen/features/reader/reader_view.dart';

import '../harness.dart';

final _course = Course.fromJson(jsonDecode(File('assets/course/en.json').readAsStringSync()) as Map<String, dynamic>);

void main() {
  Future<List<SpeedResult>> results(Harness h) async => (await h.tester.runAsync(() => h.db.select(h.db.speedResults).get()))!;

  Future<void> answer(Harness h, Passage p, {int right = 5}) async {
    for (final (i, q) in p.questions.indexed) {
      await h.tap(find.text(q.answers[i < right ? 0 : 1]));
    }
    await h.tap(find.text('Check my answers'));
  }

  testWidgets('a speed test measures speed and understanding, and shows both on Progress', (tester) async {
    final h = await Harness.start(tester, book: false);
    h.open('/progress');
    await h.settle();
    await h.tap(find.text('Reading course'));
    await h.tap(find.text('Start'));
    final p = _course.passages.first;
    expect(find.text(p.paragraphs.first), findsNothing); // time has not started
    h.mono += const Duration(minutes: 5);
    await h.tap(find.text('Start reading'));
    h.mono += const Duration(minutes: 1);
    await h.tap(find.text('I have read it'));
    expect(find.text(p.paragraphs.first), findsNothing); // no looking back during the questions
    await answer(h, p, right: 4);
    expect(find.text('${p.words} words/min'), findsOneWidget);
    expect(find.text('4 of 5'), findsOneWidget);
    final r = (await results(h)).single;
    expect((r.source, r.passage, r.wpm, r.understanding), ('test', p.id, p.words, 80));
    await h.tap(find.text('Done'));
    await h.back();
    await tester.scrollUntilVisible(find.text('Speed and understanding'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('${p.words} words/min'), findsWidgets);
    await h.end();
  });

  testWidgets('a text that was not really read is not recorded', (tester) async {
    final h = await Harness.start(tester, book: false);
    await h.go('/course/exercise');
    await h.tap(find.text('Start reading'));
    h.mono += const Duration(seconds: 5);
    await h.tap(find.text('I have read it'));
    await answer(h, _course.passages.first);
    expect(find.textContaining('too fast'), findsOneWidget);
    expect(await results(h), isEmpty);
    await h.tap(find.text('Try again'));
    expect(find.text('Start reading'), findsOneWidget);
    await h.end();
  });

  testWidgets('a lesson ends with its exercise and leads to the next', (tester) async {
    final h = await Harness.start(tester, book: false);
    await h.go('/course');
    await h.tap(find.text('Know your starting point'));
    await h.tap(find.text('Start the exercise'));
    await h.tap(find.text('Start reading'));
    h.mono += const Duration(seconds: 70);
    await h.tap(find.text('I have read it'));
    await answer(h, _course.passages.first);
    await h.tap(find.text('Next lesson'));
    expect(find.text('Read with a question'), findsOneWidget);
    await h.back();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    await h.end();
  });

  testWidgets('the mark moves along the text and can wait', (tester) async {
    final h = await Harness.start(tester, book: false);
    await h.go('/course/exercise?lesson=guide');
    await h.tap(find.text('Start reading'));
    String marked() {
      for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
        final parts = (w.text as TextSpan).children;
        if (parts != null && parts.length == 3) return (parts[1] as TextSpan).text!;
      }
      return '';
    }

    final first = marked();
    await tester.pump(const Duration(seconds: 2));
    final later = marked();
    expect(later, isNot(first));
    await h.tap(find.byTooltip('Pause'));
    final waiting = marked();
    await tester.pump(const Duration(seconds: 5));
    expect(marked(), waiting);
    await h.tap(find.byTooltip('Resume'));
    await tester.pump(const Duration(seconds: 2));
    expect(marked(), isNot(waiting));
    await h.end();
  });

  testWidgets('skimming asks for the main idea only and is not a speed', (tester) async {
    final h = await Harness.start(tester, book: false);
    await h.go('/course/exercise?lesson=skim');
    await h.tap(find.text('Start reading'));
    await h.tap(find.text('I have skimmed it'));
    await h.tap(find.text(_course.passages.first.main.answers.first));
    await h.tap(find.text('Check my answers'));
    expect(find.textContaining('words/min'), findsNothing);
    expect((await results(h)).single.source, 'skim');
    await h.back();
    h.open('/progress');
    await h.settle();
    await tester.scrollUntilVisible(find.text('Speed and understanding'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('Take a speed test to see'), findsOneWidget);
    await h.end();
  });

  Future<void> tool(Harness h, String name) async {
    await h.tap(find.byTooltip('More options'));
    await h.tap(find.text('Reading tools'));
    await h.tap(find.text(name));
  }

  testWidgets('pace training goes up after good understanding', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = tester.widget<ReaderView>(find.byType(ReaderView)).controller;
    await tool(h, 'Pace training');
    expect(find.text('200 words/min'), findsOneWidget);
    await h.tap(find.text('Start the round'));
    expect((c.autoAdvance, c.pace!.wpm, c.pace!.target), (true, 200, const Duration(minutes: 3)));
    expect(c.focus.wpm, 220); // the lens keeps its own setting
    expect(find.text('200 words/min'), findsOneWidget);
    final line = c.lensLine;
    await tester.pump(const Duration(seconds: 4));
    expect(c.lensLine, greaterThan(line));

    c.pace!.elapsed = const Duration(minutes: 3);
    for (var i = 0; i < 20 && c.autoAdvance; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(c.notice, ReaderNotice.paceDone);
    await h.tap(find.text('Well'));
    expect(find.text('210 words/min'), findsOneWidget); // the next round is ready
    expect(c.pace, isNull);
    final r = (await results(h)).single;
    expect((r.source, r.bookId, r.wpm, r.understanding), ('pace', 1, 200, 100));
    await h.back();
    await h.back();
    await h.end();
  });

  testWidgets('skimming counts nothing and keeps the reading place', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = tester.widget<ReaderView>(find.byType(ReaderView)).controller;
    final place = (c.chapter!.index, c.offset);
    await tool(h, 'Skim');
    expect((c.skimming, c.lensOn, c.clock.isPaused), (true, false, true));
    expect(c.chapter!.skipped, isNotEmpty);
    c.turnPage!(1);
    await h.settle();
    expect(c.offset, greaterThan(place.$2));
    unawaited(c.flush());
    await h.settle();
    final saved = (await tester.runAsync(() => h.db.select(h.db.readingPositions).getSingle()))!;
    expect((saved.chapter, saved.textOffset), place);
    expect(c.sessionWords, 0);

    await h.tap(find.byTooltip('Stop skimming'));
    expect((c.skimming, c.lensOn, c.clock.isPaused, c.canReturn), (false, true, false, true));
    unawaited(c.flush());
    await h.settle();
    final here = (await tester.runAsync(() => h.db.select(h.db.readingPositions).getSingle()))!;
    expect(here.textOffset, c.offset); // reading goes on here
    unawaited(c.goBack());
    await h.settle();
    expect((c.chapter!.index, c.offset), place);
    await h.back();
    await h.end();
  });
}
