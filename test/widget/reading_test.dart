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
ScrollController _scroll(Harness h) =>
    h.tester.widget<ListView>(find.descendant(of: find.byType(ReaderView), matching: find.byType(ListView))).controller!;
Rect _page(Harness h) => h.tester.getRect(find.byType(ReaderView));

/// Middle of the text at [offset] on the screen.
Offset _at(Harness h, int offset) {
  final box = _c(h).layout!.edgeOf(TextSpanRange(offset, offset + 1), end: false)!;
  return _page(h).topLeft + box.center + Offset(0, 24 - _scroll(h).offset);
}

Future<List<Highlight>> _marks(Harness h) async => (await h.tester.runAsync(() => h.db.select(h.db.highlights).get()))!;

void main() {
  testWidgets('tapping the edges turns whole pages, without losing or cutting a line', (tester) async {
    final h = await Harness.start(tester, prefs: _free);
    await h.go('/book/1');
    final c = _c(h), page = _page(h);
    final right = page.centerRight - const Offset(20, 0), left = page.centerLeft + const Offset(20, 0);
    var end = 0;
    final starts = <int>[];
    while (c.chapter!.index == 0) {
      final top = _scroll(h).offset - 24;
      final lines = c.layout!.lines.where((l) => l.top >= top - 1 && l.bottom <= top + page.height + 1).toList();
      expect(lines.first.start, lessThanOrEqualTo(end)); // nothing skipped
      end = lines.last.end;
      starts.add(lines.first.start);
      await tester.tapAt(right);
      await h.settle();
      expect(starts.length, lessThan(20));
    }
    expect(end, greaterThan(0));
    expect(starts.length, greaterThan(2));
    await tester.tapAt(left); // back to the end of the first chapter
    await h.settle();
    expect(c.chapter!.index, 0);
    expect(_scroll(h).offset, closeTo(_scroll(h).position.maxScrollExtent, 5));
    for (var i = 0; i < starts.length; i++) {
      await tester.tapAt(left);
      await h.settle();
    }
    expect((_scroll(h).offset, c.offset), (0, 0));
    await tester.tapAt(right); // two quick taps are two pages
    await tester.pump(const Duration(milliseconds: 40));
    await tester.tapAt(right);
    await h.settle();
    expect(c.offset, starts[2]);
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
    expect(box.top + 24 - _scroll(h).offset, inInclusiveRange(-1, 60));
    await h.end();
  });

  testWidgets('volume buttons turn pages only when chosen', (tester) async {
    final h = await Harness.start(tester, prefs: _free);
    await h.go('/book/1');
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown), isFalse);
    await h.settle();
    expect(_scroll(h).offset, 0);
    await h.tap(find.byTooltip('Appearance'));
    await h.tap(find.text('Turn pages with the volume buttons'));
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown), isFalse); // not behind a sheet
    Navigator.of(tester.element(find.text('Appearance').last)).pop();
    await h.settle();
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown), isTrue);
    await h.settle();
    expect(_scroll(h).offset, greaterThan(100));
    expect(await tester.sendKeyEvent(LogicalKeyboardKey.audioVolumeUp), isTrue);
    await h.settle();
    expect(_scroll(h).offset, 0);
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
    await h.tap(find.text('Note'));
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
    await h.tap(find.text('Look up'));
    expect((calls.last.method, calls.last.arguments), ('lookUp', 'mountains'));
    apps = false;
    await tester.longPressAt(_at(h, at));
    await h.settle();
    await h.tap(find.text('Look up'));
    expect(find.textContaining('No dictionary'), findsOneWidget);
    await tester.longPressAt(_at(h, at));
    await h.settle();
    await h.tap(find.text('Copy'));
    expect(copied, 'mountains');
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
