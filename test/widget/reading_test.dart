import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/text/segmentation.dart';
import 'package:readzen/features/reader/reader_controller.dart';
import 'package:readzen/features/reader/reader_view.dart';

import '../harness.dart';

const _free = {
  'focus:1': {'on': false},
};

ReaderController _c(Harness h) => h.tester.widget<ReaderView>(find.byType(ReaderView)).controller;
ReaderViewState _view(Harness h) => h.tester.state(find.byType(ReaderView));
Rect _page(Harness h) => h.tester.getRect(find.byType(ReaderView));

/// Middle of the text at [offset] on the screen.
Offset _at(Harness h, int offset) {
  final box = _c(h).layout!.edgeOf(TextSpanRange(offset, offset + 1), end: false)!;
  return _page(h).topLeft + box.center + Offset(0, pagePadding - _view(h).pages[_view(h).page].$1);
}

Future<List<Highlight>> _marks(Harness h) async => (await h.tester.runAsync(() => h.db.select(h.db.highlights).get()))!;

void main() {
  testWidgets('swipes and edge taps turn whole pages through the book', (tester) async {
    final h = await Harness.start(tester, prefs: _free);
    await h.go('/book/1');
    final c = _c(h), page = _page(h);
    final right = page.centerRight - const Offset(20, 0), left = page.centerLeft + const Offset(20, 0);
    final pages = _view(h).pages;
    expect(pages.length, greaterThan(2));
    for (final (top, bottom) in pages) {
      expect(bottom - top, lessThanOrEqualTo(page.height - 2 * pagePadding));
    }
    for (var i = 1; i < pages.length; i++) {
      i.isOdd ? await tester.tapAt(right) : await tester.dragFrom(page.center, const Offset(-250, 0));
      await h.settle();
      expect((_view(h).page, c.chapter!.index), (i, 0));
      expect(c.offset, greaterThan(0));
    }
    expect(find.text('Next chapter'), findsNothing);
    // Halfway through the swipe the next chapter is already there.
    final finger = await tester.startGesture(page.center);
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-220, 0));
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('The end of it')), findsOneWidget);
    expect(c.chapter!.index, 0);
    await finger.up();
    await h.settle();
    expect((c.chapter!.index, _view(h).page), (1, 0));
    await tester.dragFrom(page.center, const Offset(250, 0)); // back to the last page
    await h.settle();
    expect((c.chapter!.index, _view(h).page), (0, pages.length - 1));
    for (var i = 0; i < pages.length; i++) {
      await tester.tapAt(left);
      await h.settle();
    }
    expect((c.chapter!.index, _view(h).page, c.offset), (0, 0, 0));
    await tester.tapAt(right); // two quick taps are two pages
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(right);
    await h.settle();
    expect(_view(h).page, 2);
    await h.end();
  });

  testWidgets('after the last page the book is finished', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = _c(h);
    await c.goTo(1, 0);
    await h.settle();
    await tester.dragFrom(_page(h).center, const Offset(-250, 0));
    await h.settle();
    expect(find.text('You have finished this book'), findsOneWidget);
    expect(c.progress, 1);
    await tester.dragFrom(_page(h).center, const Offset(250, 0));
    await h.settle();
    expect(find.text('You have finished this book'), findsNothing);
    expect((c.chapter!.index, _view(h).page), (1, 0));
    await h.end();
  });

  testWidgets('with the lens on, a page turn brings it to the new page', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = _c(h);
    await tester.tapAt(_page(h).centerRight - const Offset(20, 60));
    await h.settle();
    final box = c.layout!.lines[c.lensLine];
    expect(c.lensLine, greaterThan(5));
    expect((_view(h).page, box.top), (1, _view(h).pages[1].$1));
    await h.end();
  });

  testWidgets('volume buttons turn pages only when chosen', (tester) async {
    final h = await Harness.start(tester, prefs: _free);
    await h.go('/book/1');
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown), isFalse);
    await h.settle();
    expect(_view(h).page, 0);
    await h.tap(find.byTooltip('Appearance'));
    await h.tap(find.text('Turn pages with the volume buttons'));
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown), isFalse); // not behind a sheet
    Navigator.of(tester.element(find.text('Appearance').last)).pop();
    await h.settle();
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown), isTrue);
    await h.settle();
    expect(_view(h).page, 1);
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeUp), isTrue);
    await h.settle();
    expect(_view(h).page, 0);
    await h.end();
  });

  testWidgets('after a jump, back returns to the place that was left', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = _c(h);
    c.select(9);
    await h.settle();
    final place = c.offset;
    Future<void> jump() async {
      await h.tap(find.byTooltip('Show reading controls'));
      await h.tap(find.text('Contents'));
      await h.tap(find.text('Part 2'));
      expect(c.chapter!.index, 1);
    }

    await jump();
    expect(find.text('Back to Part 1'), findsOneWidget);
    await tester.binding.handlePopRoute(); // Android's back button
    await h.settle();
    expect((c.chapter!.index, c.offset), (0, place));
    expect(find.textContaining('Back to'), findsNothing);
    await jump();
    await h.tap(find.byTooltip('Stay here'));
    expect(c.canReturn, isFalse);
    await tester.binding.handlePopRoute();
    await h.settle();
    expect(find.byType(ReaderView), findsNothing);
    await h.end();
  });

  testWidgets('the arrow always leaves the book', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    _c(h).select(9);
    await _c(h).goTo(1, 0, remember: true);
    await h.settle();
    await h.tap(find.byType(BackButton));
    expect(find.byType(ReaderView), findsNothing);
    await h.end();
  });

  testWidgets('search leads to the words and back', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = _c(h);
    c.select(4);
    await h.settle();
    final place = c.offset;
    await h.tap(find.byTooltip('More options'));
    await h.tap(find.text('Search in this book'));
    await tester.enterText(find.byType(TextField), 'the END');
    await h.settle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
    await h.settle();
    expect(find.text('1 place'), findsOneWidget);
    await h.tap(find.text('Part 2'));
    expect(c.chapter!.index, 1);
    expect(c.chapter!.text.substring(c.found.value!.start, c.found.value!.end), 'The end');
    await h.tap(find.textContaining('Back to'));
    expect((c.chapter!.index, c.offset), (0, place));
    await h.end();
  });

  testWidgets('a long press selects a word, dragging extends it, and it can be highlighted', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    final c = _c(h), text = c.chapter!.text;
    String selected() => text.substring(c.selection.value!.start, c.selection.value!.end);
    final sun = text.indexOf('sun'), above = text.indexOf('above');
    final finger = await tester.startGesture(_at(h, sun + 1));
    await tester.pump(const Duration(milliseconds: 700));
    expect(selected(), 'sun');
    await finger.moveTo(_at(h, above + 2));
    await h.settle();
    expect(selected(), 'sun slowly rose above');
    await finger.up();
    await h.settle();
    final offset = c.offset;
    await tester.binding.handlePopRoute(); // back only lets go of the selection
    await h.settle();
    expect((c.selection.value, c.offset), (null, offset));

    await tester.longPressAt(_at(h, sun + 1));
    await h.settle();
    final grip = find.byKey(const Key('selection-end'));
    await tester.dragFrom(tester.getCenter(grip), _at(h, above + 2) - _at(h, sun + 2));
    await h.settle();
    expect(selected(), 'sun slowly rose above');
    await h.tap(find.text('Highlight'));
    expect((await _marks(h)).single.excerpt, 'sun slowly rose above');
    expect(c.selection.value, isNull);

    // Marking across it makes one mark, and tapping it opens it.
    await tester.longPressAt(_at(h, above + 2));
    await h.settle();
    await h.tap(find.text('More'));
    await h.tap(find.text('Add note'));
    await tester.enterText(find.byType(TextField), 'Lovely');
    await h.tap(find.text('Save'));
    expect((await _marks(h)).map((m) => (m.excerpt, m.note)), [('sun slowly rose above', 'Lovely')]);
    await h.settle();
    await tester.tapAt(_at(h, text.indexOf('rose') + 1));
    await h.settle();
    expect(find.text('Lovely'), findsOneWidget);
    await h.tap(find.text('Remove highlight'));
    expect(await _marks(h), isEmpty);
    await h.end();
  });

  testWidgets('words can be looked up and copied', (tester) async {
    final h = await Harness.start(tester);
    final calls = <MethodCall>[];
    var apps = true;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('readzen/system'), (call) async {
      calls.add(call);
      return apps;
    });
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await h.go('/book/1');
    final at = _c(h).chapter!.text.indexOf('mountains') + 2;
    await tester.longPressAt(_at(h, at));
    await h.settle();
    await h.tap(find.text('More'));
    await h.tap(find.text('Look up'));
    expect((calls.last.method, calls.last.arguments), ('lookUp', 'mountains'));
    apps = false;
    await tester.longPressAt(_at(h, at));
    await h.settle();
    await h.tap(find.text('More'));
    await h.tap(find.text('Look up'));
    expect(find.textContaining('No dictionary'), findsOneWidget);
    await tester.longPressAt(_at(h, at));
    await h.settle();
    await h.tap(find.text('Copy'));
    expect(copied, 'mountains');
    await h.end();
  });

  testWidgets('an English word shows its meaning, can be said and looked up on Wikipedia', (tester) async {
    final h = await Harness.start(tester);
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('readzen/system'), (call) async {
      calls.add(call);
      return true;
    });
    await h.go('/book/1');
    final text = _c(h).chapter!.text, at = text.indexOf('mountains') + 2;
    await tester.longPressAt(_at(h, at));
    await h.settle();
    await h.settle();
    expect(find.textContaining('1. a land mass'), findsOneWidget);
    await h.tap(find.byTooltip('Say the word'));
    expect(h.tts.spoken.last, 'mountains');
    await h.tap(find.text('Wikipedia'));
    expect(calls.single.arguments, 'https://en.wikipedia.org/wiki/Special:Search?search=mountains');

    // A longer selection is not a word.
    _c(h).selection.value = TextSpanRange(at, at + 45);
    await h.settle();
    expect(find.text('Wikipedia'), findsNothing);
    expect(find.text('Translate'), findsOneWidget);
    await h.end();
  });

  testWidgets('text goes to another app to be translated or explained', (tester) async {
    final h = await Harness.start(tester);
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('readzen/system'), (call) async {
      calls.add(call);
      return call.method == 'translate';
    });
    await h.go('/book/1');
    final text = _c(h).chapter!.text, at = text.indexOf('mountains') + 2;
    Future<void> select() async {
      await tester.longPressAt(_at(h, at));
      await h.settle();
    }

    await select();
    await h.tap(find.text('Translate'));
    expect((calls.last.method, calls.last.arguments), ('translate', 'mountains'));
    expect(_c(h).selection.value, isNull);

    await select();
    await h.tap(find.text('Explain'));
    expect(calls.where((c) => c.method == 'send'), isEmpty); // first the level
    await h.tap(find.text('As if I am 12'));
    expect(calls.last.method, 'send');
    expect(calls.last.arguments, allOf(contains('12 years old'), endsWith('\n\nmountains')));
    expect(find.textContaining('No app found'), findsOneWidget);

    await select();
    await h.tap(find.text('More'));
    await h.tap(find.text('Explain paragraph'));
    await h.tap(find.text('In plain words'));
    final block = _c(h).chapter!.blocks.firstWhere((b) => at >= b.start && at < b.end);
    expect(calls.last.arguments, endsWith('\n\n${text.substring(block.start, block.end)}'));
    await h.end();
  });

  testWidgets('the time left in the chapter goes down while reading', (tester) async {
    final h = await Harness.start(tester);
    await h.db
        .into(h.db.readingSessions)
        .insert(
          ReadingSessionsCompanion.insert(
            bookId: const Value(1),
            mode: 'zen',
            startedAt: DateTime(2026),
            endedAt: DateTime(2026),
            activeSeconds: const Value(1200),
            estimatedWords: const Value(2000),
          ),
        );
    await h.go('/book/1');
    final c = _c(h);
    expect(find.text('${(c.wordsLeftInChapter / 100).ceil()} min left in chapter · 0%'), findsOneWidget); // own pace
    c.select(c.layout!.lines.length - 3);
    await h.settle();
    expect(find.textContaining('1 min left in chapter'), findsOneWidget);
    await h.end();
  });
}
