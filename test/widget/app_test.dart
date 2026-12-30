import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readzen/app.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/providers.dart';
import 'package:readzen/engines/tts/natural_tts.dart';
import 'package:readzen/features/narration/voice_store.dart';
import 'package:readzen/features/reader/reader_view.dart';

import '../harness.dart';

void main() {
  testWidgets('empty app invites an import', (tester) async {
    final h = await Harness.start(tester, book: false, text: 2);
    expect(find.text('Welcome to ReadZen'), findsOneWidget);
    await h.tap(find.text('Library'));
    expect(find.text('Your library is empty'), findsOneWidget);
    await h.end();
  });

  testWidgets('the lens moves without moving the text, and the place is kept', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    await h.controls();
    expect(find.text('Line 1 of 46'), findsNothing); // total depends on the test font
    int page() => tester.state<ReaderViewState>(find.byType(ReaderView)).page;
    expect(page(), 0);
    for (var i = 0; i < 4; i++) {
      await h.tap(find.byTooltip('Next line'));
    }
    expect(find.textContaining('Line 5 of'), findsOneWidget);
    expect(page(), 0);
    await tester.drag(find.byKey(const Key('lens-handle')), const Offset(0, 90));
    await h.settle();
    expect(find.textContaining('Line 5 of'), findsNothing);
    final line = tester.widget<Text>(find.textContaining(RegExp(r'^Line \d+ of'))).data;

    // Rotating keeps the same text in focus.
    final before = await _offset(h);
    tester.view.physicalSize = const Size(844, 390);
    await h.settle();
    expect(await _offset(h), before);
    tester.view.physicalSize = const Size(390, 844);
    await h.settle();
    expect(find.text(line!), findsOneWidget);
    await h.end();
  });

  testWidgets('step buttons, position and text are exposed to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await Harness.start(tester);
    await h.go('/book/1');
    await h.controls();
    expect(find.bySemanticsLabel(RegExp('^The morning sun')), findsWidgets);
    expect(find.byTooltip('Previous line'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
    await h.end();
  });

  testWidgets('narration plays, follows and stops', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    await h.controls();
    await h.tap(find.text('Listen'));
    expect(find.textContaining('Offline voice'), findsOneWidget);
    expect(h.tts.spoken, ['One']);
    h.tts.finish();
    await h.settle();
    expect(h.tts.spoken.last, 'The morning sun slowly rose above the distant mountains.');
    await h.tap(find.byTooltip('Stop reading aloud'));
    expect(find.textContaining('Offline voice'), findsNothing);
    await h.end();
  });

  testWidgets('natural voices are offered, listed and removed', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/settings');
    await tester.scrollUntilVisible(find.text('Get natural voices'), 200, scrollable: find.byType(Scrollable).first);
    h.folders.add('other.tar.bz2', [1, 2, 3]);
    await h.tap(find.text('Add the downloaded file'));
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    await h.settle();
    expect(find.textContaining('This is not the right file'), findsOneWidget);
    await h.tap(find.byType(TextButton).last);
    final folder = VoiceStore.folder(h.storage);
    await tester.runAsync(() async {
      await folder.create(recursive: true);
      for (final n in naturalVoiceFiles) {
        await File('${folder.path}/$n').writeAsBytes([1]);
      }
    });
    // Files are read outside the test's clock.
    Future<void> files() async {
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
        await tester.pump();
      }
    }

    h.container.invalidate(naturalVoicesProvider);
    await files();
    expect(find.text('Get natural voices'), findsNothing);
    await tester.scrollUntilVisible(find.byTooltip('Remove natural voices'), -100, scrollable: find.byType(Scrollable).first);
    await h.tap(find.byTooltip('Remove natural voices'));
    await h.tap(find.text('Delete'));
    await files();
    expect(folder.existsSync(), isFalse);
    expect(find.text('Get natural voices'), findsOneWidget);
    await h.end();
  });

  testWidgets('a missing voice is explained', (tester) async {
    final h = await Harness.start(tester);
    h.tts.voices = const [];
    await h.go('/book/1');
    await h.controls();
    await h.tap(find.text('Listen'));
    expect(find.textContaining('No offline voice'), findsOneWidget);
    await h.end();
  });

  testWidgets('sleepy answers offer rest', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/book/1');
    await h.tap(find.byTooltip('More options'));
    await h.tap(find.text('Reading tools'));
    await h.tap(find.text('How alert are you?'));
    await h.tap(find.text('Very sleepy'));
    expect(find.text('Time to rest'), findsOneWidget);
    await h.tap(find.text('Stop reading'));
    expect(find.byType(ReaderView), findsNothing);
    expect((await h.db.select(h.db.alertnessChecks).get()).single.rating, 4);
    await h.end();
  });

  testWidgets('recording needs consent, and unsaved audio is deleted', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/speak/1/0/4/60');
    await h.tap(find.text('Record'));
    expect(h.recorder.open, isFalse);
    await h.tap(find.text('Agree'));
    expect(h.recorder.open, isTrue);
    expect(find.text('Recording…'), findsOneWidget);
    await h.tap(find.text('Stop recording'));
    expect(h.recorder.open, isFalse);
    expect(find.textContaining('Not saved'), findsOneWidget);
    final path = h.recorder.path!;
    expect(File(path).existsSync(), isTrue);
    h.container.read(routerProvider).pop();
    await h.settle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await h.settle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    expect(File(path).existsSync(), isFalse);
    await h.end();
  });

  testWidgets('denied microphone leaves an explanation', (tester) async {
    final h = await Harness.start(tester, prefs: {'speakConsent': true});
    h.recorder.allowed = false;
    await h.go('/speak/1/0/4/60');
    await h.tap(find.text('Record'));
    expect(find.textContaining('Without microphone access'), findsOneWidget);
    await h.end();
  });

  testWidgets('feedback marks words and can be saved', (tester) async {
    final h = await Harness.start(tester, prefs: {'speakConsent': true});
    await h.db
        .into(h.db.speechModels)
        .insert(
          SpeechModelsCompanion.insert(name: 'm', folder: 'm', languages: 'multi', sha256: 'x', sizeBytes: 1, installedAt: DateTime(2026)),
        );
    h.recognizer.text = 'the morning moon slowly above the the distant';
    await h.go('/speak/1/0/4/60');
    await h.tap(find.text('Record'));
    await h.tap(find.text('Stop recording'));
    await h.tap(find.text('Get feedback'));
    expect(find.text('Reading accuracy and fluency estimate'), findsOneWidget);
    expect(find.textContaining('Heard differently'), findsOneWidget);
    await h.tap(find.text('Save'));
    expect((await h.db.select(h.db.assessments).get()).single.engine, 'fake');
    await h.end();
  });

  testWidgets('an eye break finishes and is recorded', (tester) async {
    final h = await Harness.start(tester);
    await h.go('/break/eyeRest');
    expect(find.textContaining('Look away from the screen'), findsOneWidget);
    await h.tap(find.text('Skip'));
    await h.settle();
    final events = await h.db.select(h.db.breakEvents).get();
    expect((events.single.type, events.single.status), ('eyeRest', 'skipped'));
    await h.end();
  });
}

Future<int> _offset(Harness h) async {
  final view = h.tester.widget<ReaderView>(find.byType(ReaderView));
  return view.controller.offset;
}
