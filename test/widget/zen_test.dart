import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/providers.dart';
import 'package:readzen/features/library/library_screen.dart';
import 'package:readzen/features/speak/speak_screen.dart';

import '../harness.dart';

void main() {
  testWidgets('a retreat starts quietly, pauses, mutes and ends', (tester) async {
    final h = await Harness.start(tester);
    h.open('/zen');
    await h.settle();
    await h.tap(find.text('Mountain Lake'));
    expect(find.byTooltip('Turn sound on'), findsOneWidget); // silent by default
    await h.tap(find.text('5 min'));
    await h.tap(find.text('Begin retreat'));
    expect(find.text('Begin retreat'), findsNothing);
    expect(find.text('05:00'), findsOneWidget);
    await h.tap(find.byTooltip('Turn sound on'));
    expect(h.container.read(prefsProvider).breakSound, isTrue);
    await h.tap(find.byTooltip('Turn sound off'));
    await h.tap(find.text('Pause'));
    expect(find.text('Resume'), findsOneWidget);
    // A tap on the scene must not hide the controls while paused.
    await tester.tapAt(const Offset(195, 300));
    await h.settle();
    expect(find.text('Resume'), findsOneWidget);
    await h.tap(find.text('End retreat'));
    expect(find.text('Explore retreats'), findsOneWidget);
    final event = await h.db.select(h.db.breakEvents).getSingle();
    expect((event.retreatId, event.status), ('lake', 'skipped'));
    await h.end();
  });

  testWidgets('a tap hides and shows the controls of a running retreat', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/retreat/garden');
    await h.tap(find.text('Begin retreat'));
    expect(find.text('Pause'), findsOneWidget);
    await tester.tapAt(const Offset(195, 300));
    await h.settle();
    expect(find.text('Pause'), findsNothing);
    expect(find.text('03:00'), findsOneWidget);
    await tester.tapAt(const Offset(195, 300));
    await h.settle();
    expect(find.text('Pause'), findsOneWidget);
    await h.end();
  });

  testWidgets('home leads straight to practising the current paragraph', (tester) async {
    final h = await Harness.start(tester);
    await h.tap(find.text('Practise aloud'));
    expect(find.byType(SpeakScreen), findsOneWidget);
    await h.end();
  });

  testWidgets('the focus button switches the lens', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    expect(find.byTooltip('Next line'), findsOneWidget);
    await h.tap(find.text('Focus'));
    expect(find.byTooltip('Next line'), findsNothing);
    await h.tap(find.text('Focus'));
    expect(find.byTooltip('Next line'), findsOneWidget);
    await h.end();
  });

  testWidgets('the library can be a list and sorted', (tester) async {
    final h = await Harness.start(tester);
    h.open('/library');
    await h.settle();
    expect(find.text('Not started'), findsOneWidget);
    await h.tap(find.byTooltip('Show as list'));
    expect(find.text('A. Writer · Not started'), findsOneWidget);
    await h.tap(find.byTooltip('Sort by'));
    await h.tap(find.text('Title'));
    final prefs = h.container.read(prefsProvider);
    expect((prefs.libraryList, prefs.librarySort.name), (true, 'title'));
    final book = (await h.db.select(h.db.books).get()).single;
    final books = [book.copyWith(title: 'b'), book.copyWith(title: 'A'), book.copyWith(title: 'c', progress: 1)];
    sortBooks(books, prefs.librarySort);
    expect([for (final b in books) b.title], ['A', 'b', 'c']);
    await h.end();
  });
}
