import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:readzen/app.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/providers.dart';
import 'package:readzen/core/settings/prefs.dart';
import 'package:readzen/core/storage.dart';
import 'package:readzen/core/system/system_channel.dart';
import 'package:readzen/engines/asr/wav.dart';
import 'package:readzen/engines/audio_focus.dart';
import 'package:readzen/engines/sound_player.dart';
import 'package:readzen/engines/tts/local_tts.dart';
import 'package:readzen/features/library/book_repository.dart';
import 'package:readzen/features/speak/recorder.dart';

import '../test/epub_fixture.dart';

/// Runs on a device with the real database, speech, audio and microphone.
/// Uses its own folder and database, not the user's library.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('import, read, restart and resume', (tester) async {
    final root = Directory(p.join((await getTemporaryDirectory()).path, 'integration'));
    if (await root.exists()) await root.delete(recursive: true);
    final storage = AppStorage(root);
    await storage.prepare();

    Future<(AppDatabase, ProviderContainer)> launch() async {
      final db = AppDatabase(NativeDatabase(File(p.join(root.path, 'test.sqlite'))));
      if ((await db.select(db.books).get()).isEmpty) {
        await BookRepository(db, storage).import(
          'a.epub',
          Stream.value(buildEpub(['<h1>One</h1>${'<p>${'The morning sun slowly rose above the distant mountains. ' * 4}</p>' * 40}'])),
        );
      }
      final container = ProviderContainer(
        overrides: [
          dbProvider.overrideWithValue(db),
          storageProvider.overrideWithValue(storage),
          prefsProvider.overrideWith(() => PrefsNotifier(Prefs(const {'locale': 'en'}))),
        ],
      );
      await tester.pumpWidget(UncontrolledProviderScope(key: UniqueKey(), container: container, child: const ReadZenApp()));
      await _frames(tester);
      container.read(routerProvider).push('/book/1');
      await _frames(tester);
      await tester.tap(find.byTooltip('Show reading controls'));
      await _frames(tester);
      await tester.tap(find.text('Reading session'));
      await _frames(tester);
      return (db, container);
    }

    Future<void> close((AppDatabase, ProviderContainer) app) async {
      await tester.pumpWidget(const SizedBox());
      await _frames(tester);
      app.$2.dispose();
      await app.$1.close();
    }

    final first = await launch();
    for (var i = 0; i < 9; i++) {
      await tester.tap(find.byTooltip('Next line'));
      await _frames(tester, 3);
    }
    expect(find.textContaining('Line 10 of'), findsOneWidget);
    await close(first);

    final second = await launch();
    expect(find.textContaining('Line 10 of'), findsOneWidget);
    await close(second);
    await root.delete(recursive: true);
  });

  testWidgets('native speech, sound, storage and microphone respond', (tester) async {
    expect(await SystemChannel.freeSpace(), greaterThan(0));

    final tts = AndroidTts();
    final voices = await tts.offlineVoices('en');
    debugPrint('offline English voices: ${voices.length}; Dutch: ${(await tts.offlineVoices('nl')).length}');
    if (voices.isNotEmpty) {
      var words = 0;
      final done = await tts.speak('This is a short test.', voice: voices.first, volume: 0, onWord: (_, _) => words++);
      expect(done, isTrue);
      debugPrint('word callbacks: $words');
      final cut = tts.speak('This much longer sentence is stopped before it is finished.', voice: voices.first, volume: 0);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await tts.stop();
      expect(await cut, isFalse);
    }

    final focus = SystemAudioFocus();
    final player = DeviceSoundPlayer();
    await focus.acquire(() {});
    await player.loopAsset('assets/ambience/waves.wav', 0);
    await player.pause();
    await player.dispose();
    await focus.release();

    final recorder = MicrophoneRecorder();
    if (await recorder.requestPermission()) {
      final file = File(p.join((await getTemporaryDirectory()).path, 'mic.wav'));
      var levels = 0;
      await recorder.start(file.path, onLevel: (_) => levels++, onInterrupted: () {});
      await Future<void>.delayed(const Duration(seconds: 2));
      await recorder.stop();
      final wav = readWav(await file.readAsBytes());
      expect(wav.rate, 16000);
      expect(wav.samples.length, inInclusiveRange(16000, 48000));
      expect(levels, greaterThan(5));
      await file.delete();
    }
  });
}

Future<void> _frames(WidgetTester tester, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}
