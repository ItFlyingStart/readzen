import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readzen/core/providers.dart';
import 'package:readzen/core/settings/focus_settings.dart';
import 'package:readzen/core/settings/prefs.dart';
import 'package:readzen/core/text/segmentation.dart';
import 'package:readzen/features/focus_lens/focus_lens.dart';
import 'package:readzen/features/reader/reader_controller.dart';
import 'package:readzen/features/reader/reader_view.dart';

import '../harness.dart';

ReaderController _c(Harness h) => h.tester.widget<ReaderView>(find.byType(ReaderView)).controller;
FocusSettings _focus(Harness h) => h.container.read(prefsProvider).focus(1);
ListView _list(Harness h) => h.tester.widget<ListView>(find.descendant(of: find.byType(ReaderView), matching: find.byType(ListView)));

/// Middle of a line on the screen.
Offset _at(Harness h, int line) {
  final v = _c(h).layout!.lines[line];
  final page = h.tester.getTopLeft(find.byType(ReaderView));
  return page + Offset(120, (v.top + v.bottom) / 2 + 24 - _list(h).controller!.offset);
}

LensPainter _painter(Harness h) =>
    h.tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((p) => p.painter).whereType<LensPainter>().single;

void main() {
  testWidgets('a book opens with a quiet page and a window of three lines', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    expect(find.text('Focus'), findsNothing);
    expect(find.byTooltip('Move the lens automatically'), findsNothing);
    final c = _c(h);
    c.select(4);
    await h.settle();
    final lines = c.layout!.lines;
    expect(_painter(h).position.value, (lines[4].top, lines[6].bottom));
    await h.end();
  });

  testWidgets('taps move the lens, show the controls and hide them again', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = _c(h);
    await tester.tapAt(_at(h, 6));
    await h.settle();
    expect(c.lensLine, 6);
    expect(find.text('Focus'), findsNothing);
    final scrolled = _list(h).controller!.offset;
    await tester.tapAt(_at(h, 7)); // inside the window
    await h.settle();
    expect((c.lensLine, _list(h).controller!.offset), (6, scrolled));
    expect(find.text('Focus'), findsOneWidget);
    await tester.tapAt(_at(h, 2)); // outside, but the controls go first
    await h.settle();
    expect(c.lensLine, 6);
    expect(find.text('Focus'), findsNothing);
    await tester.dragFrom(_at(h, 8), const Offset(0, -200)); // scrolling is free
    await h.settle();
    expect(c.lensLine, 6);
    expect(_list(h).controller!.offset, greaterThan(scrolled));
    await tester.longPressAt(_at(h, 14));
    await h.settle();
    await h.tap(find.text('More'));
    expect(find.text('Listen from here'), findsOneWidget);
    await h.end();
  });

  testWidgets('scrolling past the lens takes it along, and keeps the place', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    var c = _c(h);
    final page = tester.getSize(find.byType(ReaderView)).height;
    (double, double) lens() {
      final v = _painter(h).position.value!, shift = 24 - _list(h).controller!.offset;
      return (v.$1 + shift, v.$2 + shift);
    }

    await tester.dragFrom(_at(h, 8), const Offset(0, -20)); // still in sight, so it stays
    await h.settle();
    expect(c.lensLine, 0);
    await tester.pump(const Duration(seconds: 30));
    final start = tester.getCenter(find.byType(ReaderView));
    await tester.dragFrom(start, Offset(0, -page * 0.8));
    await h.settle();
    final down = c.lensLine;
    expect(down, greaterThan(3));
    expect(lens().$1, inInclusiveRange(-1, 90));
    await tester.dragFrom(start, Offset(0, page * 0.2)); // back, with the lens in sight
    await h.settle();
    expect(c.lensLine, down);
    await tester.dragFrom(start, Offset(0, -page * 0.6));
    await h.settle();
    final place = c.offset;
    await h.controls();
    await h.tap(find.text('Bookmark'));
    final marks = await tester.runAsync(() => h.db.select(h.db.bookmarks).get());
    expect(marks!.single.textOffset, place);
    await h.back();
    await h.go('/book/1');
    c = _c(h);
    expect(c.offset, place);
    await tester.dragFrom(start, Offset(0, page * 0.45)); // the lens leaves at the bottom
    await h.settle();
    expect(lens().$1, greaterThan(0));
    expect(lens().$2, lessThanOrEqualTo(page + 1));
    await h.end();
  });

  testWidgets('scrolling while listening leaves the spoken place alone', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    await h.controls();
    await h.tap(find.text('Listen'));
    final c = _c(h);
    final place = c.offset;
    await tester.dragFrom(_at(h, 6), const Offset(0, -300));
    await h.settle();
    expect(c.offset, place);
    await h.end();
  });

  testWidgets('placing the lens never moves the page', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = _c(h);
    final handle = find.byKey(const Key('lens-handle'));
    await tester.dragFrom(_at(h, 8), const Offset(0, -150));
    await h.settle();
    final offset = _list(h).controller!.offset;
    final low = c.layout!.lineAtY(offset + tester.getSize(find.byType(ReaderView)).height * 0.85);
    await tester.tapAt(_at(h, low - 4));
    await h.settle();
    expect((c.lensLine, _list(h).controller!.offset), (low - 4, offset));
    await tester.timedDrag(handle, const Offset(0, 60), const Duration(milliseconds: 500));
    await h.settle();
    expect(c.lensLine, greaterThan(low - 4));
    expect(_list(h).controller!.offset, offset);
    await h.end();
  });

  testWidgets('modes and options are chosen in the sheet and kept for the book only', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    await h.controls();
    await h.tap(find.text('Focus'));
    await h.tap(find.text('Ruler'));
    expect(_focus(h).mode, FocusMode.ruler);
    expect(find.textContaining('Dimming'), findsNothing);
    await h.tap(find.text('Window'));
    await h.tap(find.text('Paper'));
    final slider = find.byType(Slider).first;
    await tester.ensureVisible(slider);
    await h.settle();
    await tester.tapAt(tester.getTopRight(slider) + Offset(-26, tester.getSize(slider).height / 2));
    await h.settle();
    expect(_focus(h).lines, 7);
    expect(h.container.read(prefsProvider).focus(2).lines, 3);
    expect(h.container.read(prefsProvider).reader(1).palette, 'paper');
    final stored = await tester.runAsync(() => loadPrefs(h.db));
    expect(stored!.focus(1).lines, 7);
    await h.tap(find.text('Reset the lens for this book'));
    expect(_focus(h).lines, 3);
    await h.tap(find.text('Show the lens'));
    expect(_c(h).lensOn, isFalse);
    await h.tap(find.text('Done'));
    expect(find.byKey(const Key('lens-handle')), findsNothing);
    await h.end();
  });

  testWidgets('timed movement starts on request and a touch only pauses it', (tester) async {
    final h = await Harness.start(
      tester,
      prefs: {
        'focus:1': {'auto': true, 'wpm': 600},
      },
    );
    await h.go('/book/1');
    final c = _c(h);
    await tester.pump(const Duration(seconds: 5));
    expect((c.autoAdvance, c.lensLine), (false, 0)); // never by itself
    await h.tap(find.byTooltip('Move the lens automatically'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final line = c.lensLine;
    expect(line, greaterThan(2));
    await tester.tapAt(_at(h, line + 6));
    await h.settle();
    expect((c.autoAdvance, c.lensLine), (false, line));
    expect(find.text('Focus'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    expect(c.lensLine, line);

    await h.tap(find.byTooltip('Move the lens automatically'));
    expect(c.autoAdvance, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    expect(c.autoAdvance, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle();
    expect(c.autoAdvance, isFalse); // resumes only on request
    await h.end();
  });

  testWidgets('without pause on touch the lens waits for the finger and goes on', (tester) async {
    final h = await Harness.start(
      tester,
      prefs: {
        'focus:1': {'auto': true, 'wpm': 600, 'pauseOnTouch': false},
      },
    );
    await h.go('/book/1');
    final c = _c(h);
    await h.tap(find.byTooltip('Move the lens automatically'));
    final finger = await tester.startGesture(tester.getCenter(find.byKey(const Key('lens-handle'))));
    final line = c.lensLine;
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect((c.autoAdvance, c.lensLine), (true, line));
    await finger.cancel();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(c.lensLine, greaterThan(line));
    await h.end();
  });

  testWidgets('after a chapter it asks, then goes on in the next', (tester) async {
    final h = await Harness.start(
      tester,
      prefs: {
        'focus:1': {'auto': true, 'wpm': 600},
      },
    );
    await h.go('/book/1');
    final c = _c(h);
    c.select(c.layout!.lines.length - 1, jump: true);
    await h.settle();
    await h.tap(find.byTooltip('Move the lens automatically'));
    await tester.pump(const Duration(seconds: 3));
    await h.settle();
    expect((c.autoAdvance, c.chapter!.index), (false, 0));
    expect(find.textContaining('End of this chapter'), findsOneWidget);
    await h.tap(find.widgetWithText(FilledButton, 'Next chapter').last);
    expect((c.autoAdvance, c.chapter!.index), (true, 1));
    expect(find.textContaining('End of this chapter'), findsNothing);
    await h.end();
  });

  testWidgets('the lens follows spoken words, and stopping is always possible', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    await h.controls();
    await h.tap(find.text('Listen'));
    h.tts.finish();
    await h.settle();
    final c = _c(h);
    final sentence = c.marks.value.sentence!;
    final next = c.layout!.lines[c.lensLine + 1].start;
    expect(next, lessThan(sentence.end)); // the sentence takes two lines
    c.onSpeech(sentence, TextSpanRange(next + 1, next + 4));
    await h.settle();
    expect(c.layout!.lines[c.lensLine].start, next);
    await h.tap(find.byTooltip('Hide reading controls'));
    expect(find.byTooltip('Stop reading aloud'), findsOneWidget);
    expect(c.sessionWords, 0); // listening is not reading
    await h.end();
  });

  testWidgets('screen readers always have the controls, and motion can be off', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
      disableAnimations: true,
    );
    final h = await Harness.start(tester);
    await h.go('/book/1');
    expect(find.byTooltip('Next line'), findsOneWidget);
    await tester.tap(find.byTooltip('Next line'));
    await tester.pump();
    final c = _c(h);
    expect(_painter(h).position.value!.$1, c.layout!.lines[1].top); // no gliding
    await h.end();
  });

  testWidgets('a missing voice offers the lens instead', (tester) async {
    final h = await Harness.start(tester);
    h.tts.voices = const [];
    await h.go('/book/1');
    await h.controls();
    await h.tap(find.text('Listen'));
    await h.tap(find.text('Read with the lens'));
    expect(find.textContaining('No offline voice'), findsNothing);
    expect(find.byKey(const Key('lens-handle')), findsOneWidget);
    await h.end();
  });
}
