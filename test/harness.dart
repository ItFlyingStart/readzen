import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readzen/app.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/providers.dart';
import 'package:readzen/core/settings/prefs.dart';
import 'package:readzen/core/storage.dart';
import 'package:readzen/features/library/book_repository.dart';

import 'epub_fixture.dart';
import 'fakes.dart';

class Harness {
  Harness(this.tester, this.db, this.storage, this.container);
  final WidgetTester tester;
  final AppDatabase db;
  final AppStorage storage;
  final ProviderContainer container;
  final tts = FakeTts();
  final recorder = FakeRecorder();
  final recognizer = FakeRecognizer();
  final folders = FakeFolders();

  /// Time for the exercises of the course.
  Duration mono = Duration.zero;

  static Future<Harness> start(
    WidgetTester tester, {
    String locale = 'en',
    Size size = const Size(390, 844),
    double text = 1,
    Map<String, Object?> prefs = const {},
    bool book = true,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    const system = MethodChannel('readzen/system');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(system, (_) async => null);
    final db = memoryDb();
    final dir = await tester.runAsync(() => Directory.systemTemp.createTemp('readzen_w'));
    final storage = AppStorage(dir!);
    await tester.runAsync(() async {
      await storage.prepare();
      if (book) {
        await BookRepository(db, storage).import(
          'a.epub',
          Stream.value(
            buildEpub([
              '<h1>One</h1>${'<p>${'The morning sun slowly rose above the distant mountains. ' * 4}</p>' * 12}',
              '<p>The end of it.</p>',
            ]),
          ),
        );
      }
    });
    late Harness h;
    final container = ProviderContainer(
      overrides: [
        dbProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(storage),
        prefsProvider.overrideWith(() => PrefsNotifier(Prefs({'locale': locale, ...prefs}))),
        ttsProvider.overrideWith((_) => h.tts),
        audioFocusProvider.overrideWith((_) => FakeFocus()),
        soundPlayerProvider.overrideWith((_) => FakePlayer.new),
        recorderProvider.overrideWith((_) => h.recorder),
        recognizerProvider.overrideWith((_) => h.recognizer),
        monotonicProvider.overrideWith(
          (_) =>
              () => h.mono,
        ),
        folderAccessProvider.overrideWith((_) => h.folders),
      ],
    );
    h = Harness(tester, db, storage, container);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const ReadZenApp()));
    await h.settle();
    return h;
  }

  /// Timers on some screens never settle, so pump a fixed number of frames.
  Future<void> settle() async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> go(String path) async {
    container.read(routerProvider).push(path);
    await settle();
  }

  /// Switches tab without adding a page to go back to.
  void open(String path) => container.read(routerProvider).go(path);

  Future<void> back() async {
    container.read(routerProvider).pop();
    await settle();
  }

  Future<void> tap(Finder f) async {
    await tester.ensureVisible(f.first);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(f.first);
    await settle();
  }

  /// Shows the reading controls with the step buttons.
  Future<void> controls() async {
    await tap(find.byTooltip('Show reading controls'));
    if (find.text('Reading session').evaluate().isNotEmpty) await tap(find.text('Reading session'));
  }

  Future<void> end() async {
    await tester.pumpWidget(const SizedBox());
    await settle();
    container.dispose();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await db.close();
      await storage.root.delete(recursive: true);
    });
  }
}
