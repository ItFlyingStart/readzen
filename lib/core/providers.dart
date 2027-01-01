import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../engines/asr/speech_recognizer.dart';
import '../engines/audio_focus.dart';
import '../engines/sound_player.dart';
import '../engines/tts/local_tts.dart';
import '../engines/tts/natural_tts.dart';
import '../features/goals/goal_rules.dart';
import '../features/library/book_repository.dart';
import '../features/library/folder_import.dart';
import '../features/narration/voice_store.dart';
import '../features/speak/recorder.dart';
import 'database/database.dart';
import 'settings/prefs.dart';
import 'storage.dart';

// Overridden in main() and in tests.
final dbProvider = Provider<AppDatabase>((_) => throw UnimplementedError());
final storageProvider = Provider<AppStorage>((_) => throw UnimplementedError());
final prefsProvider = NotifierProvider<PrefsNotifier, Prefs>(() => PrefsNotifier(const Prefs()));

final ttsProvider = Provider<LocalTts>((ref) {
  final storage = ref.watch(storageProvider);
  return AllVoices(
    natural: NaturalTts(voices: VoiceStore.folder(storage), temp: Directory(p.join(storage.temp.path, 'speech'))),
    android: AndroidTts(),
  );
});
final voiceStoreProvider = Provider((ref) => VoiceStore(ref.watch(storageProvider)));

/// Bytes the natural voices take, or null without them.
final naturalVoicesProvider = FutureProvider<int?>((ref) => ref.watch(voiceStoreProvider).installed());
final audioFocusProvider = Provider<AudioFocus>((ref) => SystemAudioFocus());
final soundPlayerProvider = Provider<SoundPlayer Function()>((ref) => DeviceSoundPlayer.new);
final recorderProvider = Provider<VoiceRecorder>((ref) => MicrophoneRecorder());
final recognizerProvider = Provider<SpeechRecognizer>((ref) => WhisperRecognizer());

/// Replaced in tests to control the date.
final nowProvider = Provider<DateTime Function()>((_) => DateTime.now);

final bookRepositoryProvider = Provider((ref) => BookRepository(ref.watch(dbProvider), ref.watch(storageProvider)));

final folderAccessProvider = Provider<FolderAccess>((_) => AndroidFolderAccess());

final booksProvider = StreamProvider<List<Book>>((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.books)..orderBy([
        (b) => OrderingTerm(expression: coalesce([b.openedAt, b.importedAt]), mode: OrderingMode.desc),
      ]))
      .watch();
});
final categoriesProvider = StreamProvider<List<Category>>((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.categories)..orderBy([(c) => OrderingTerm(expression: c.name)])).watch();
});
final daysProvider = StreamProvider<Map<String, DayTotal>>((ref) => ref.watch(dbProvider).watchDays());
final goalsProvider = StreamProvider<Map<String, Goal>>((ref) => ref.watch(dbProvider).watchGoals());
final sessionsProvider = StreamProvider<List<ReadingSession>>((ref) {
  final db = ref.watch(dbProvider);
  return db.select(db.readingSessions).watch();
});
final alertnessProvider = StreamProvider<List<AlertnessCheck>>((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.alertnessChecks)..orderBy([(a) => OrderingTerm(expression: a.createdAt, mode: OrderingMode.desc)])).watch();
});
final listeningProvider = StreamProvider<List<ListeningSession>>((ref) {
  final db = ref.watch(dbProvider);
  return db.select(db.listeningSessions).watch();
});
final recordingsProvider = StreamProvider<List<Recording>>((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.recordings)..orderBy([(a) => OrderingTerm(expression: a.createdAt, mode: OrderingMode.desc)])).watch();
});
final checkpointsProvider = StreamProvider<List<Checkpoint>>((ref) {
  final db = ref.watch(dbProvider);
  return db.select(db.checkpoints).watch();
});
final assessmentsProvider = StreamProvider<List<Assessment>>((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.assessments)..orderBy([(a) => OrderingTerm(expression: a.createdAt, mode: OrderingMode.desc)])).watch();
});
final speedResultsProvider = StreamProvider<List<SpeedResult>>((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(db.speedResults)..orderBy([(r) => OrderingTerm(expression: r.id)])).watch();
});

/// Time that clock changes cannot influence.
final monotonicProvider = Provider<Duration Function()>((_) {
  final watch = Stopwatch()..start();
  return () => watch.elapsed;
});
final modelsProvider = StreamProvider<List<SpeechModel>>((ref) {
  final db = ref.watch(dbProvider);
  return db.select(db.speechModels).watch();
});

class TodaySummary {
  const TodaySummary(this.total, this.goal, this.streakDays);
  final DayTotal total;
  final Goal goal;
  final int streakDays;
  double get fraction => goal.target == 0 ? 1 : (goal.valueOf(total) / goal.target).clamp(0, 1).toDouble();
}

final todayProvider = Provider<TodaySummary>((ref) {
  final days = ref.watch(daysProvider).value ?? const {};
  final goals = ref.watch(goalsProvider).value ?? const {};
  final today = localDate(ref.watch(nowProvider)());
  return TodaySummary(days[today] ?? DayTotal(today, 0, 0), goalOn(today, goals), streak(today, days, goals));
});
