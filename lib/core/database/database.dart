import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/goals/goal_rules.dart';
import '../text/segmentation.dart';

part 'database.g.dart';

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

class Books extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get author => text().withDefault(const Constant(''))();
  TextColumn get format => text()();
  TextColumn get language => text().withDefault(const Constant(''))();
  TextColumn get contentHash => text().unique()();

  /// Folder name below the app's private `books` directory.
  TextColumn get folder => text()();
  BoolColumn get hasCover => boolean().withDefault(const Constant(false))();
  IntColumn get categoryId => integer().nullable().references(Categories, #id, onDelete: KeyAction.setNull)();
  IntColumn get totalWords => integer()();
  RealColumn get progress => real().withDefault(const Constant(0))();
  TextColumn get mode => text().withDefault(const Constant('zen'))();
  DateTimeColumn get importedAt => dateTime()();
  DateTimeColumn get openedAt => dateTime().nullable()();
}

class Chapters extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get ordinal => integer()();
  TextColumn get title => text().nullable()();

  /// Canonical text. Every stored position is a UTF-16 offset into this value.
  TextColumn get content => text()();
  TextColumn get blocks => text()();
  IntColumn get wordCount => integer()();
  @override
  List<Set<Column>> get uniqueKeys => [
    {bookId, ordinal},
  ];
}

class ReadingPositions extends Table {
  IntColumn get bookId => integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get chapter => integer()();
  IntColumn get textOffset => integer()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {bookId};
}

/// A saved place, with an optional note.
class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get chapter => integer()();
  IntColumn get textOffset => integer()();
  TextColumn get excerpt => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
}

class ReadingSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().nullable().references(Books, #id, onDelete: KeyAction.setNull)();
  TextColumn get mode => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();
  IntColumn get activeSeconds => integer().withDefault(const Constant(0))();
  IntColumn get estimatedWords => integer().withDefault(const Constant(0))();
}

/// Text read on a local day, merged so rereading is never counted twice.
class ReadRanges extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get chapter => integer()();
  TextColumn get date => text()();
  IntColumn get rangeStart => integer()();
  IntColumn get rangeEnd => integer()();
}

class DailyGoals extends Table {
  TextColumn get effectiveFrom => text()();
  TextColumn get metric => text()();
  IntColumn get target => integer()();
  @override
  Set<Column> get primaryKey => {effectiveFrom};
}

class DailyProgress extends Table {
  TextColumn get date => text()();
  IntColumn get words => integer().withDefault(const Constant(0))();
  IntColumn get activeSeconds => integer().withDefault(const Constant(0))();
  @override
  Set<Column> get primaryKey => {date};
}

class Sprints extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().nullable().references(Books, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get endedAt => dateTime()();
  IntColumn get activeSeconds => integer()();
  IntColumn get estimatedWords => integer()();
  BoolColumn get completed => boolean()();
}

class Checkpoints extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get chapter => integer()();
  IntColumn get textOffset => integer()();
  TextColumn get status => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime()();
}

class AlertnessChecks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().nullable().references(Books, #id, onDelete: KeyAction.setNull)();
  IntColumn get rating => integer()();
  TextColumn get mode => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class BreakEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  TextColumn get retreatId => text().nullable()();
  TextColumn get status => text()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();
}

class ListeningSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().nullable().references(Books, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get seconds => integer()();
}

class Recordings extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get bookId => integer().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get chapter => integer()();
  IntColumn get rangeStart => integer()();
  IntColumn get rangeEnd => integer()();
  TextColumn get fileName => text()();
  IntColumn get durationMs => integer()();
  TextColumn get language => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class Assessments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get recordingId => integer().references(Recordings, #id, onDelete: KeyAction.cascade)();
  TextColumn get engine => text()();
  TextColumn get language => text()();
  TextColumn get transcript => text()();
  TextColumn get result => text()();
  DateTimeColumn get createdAt => dateTime()();
}

class SpeechModels extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get folder => text()();
  TextColumn get languages => text()();
  TextColumn get license => text().withDefault(const Constant(''))();
  TextColumn get version => text().withDefault(const Constant(''))();
  TextColumn get sha256 => text()();
  IntColumn get sizeBytes => integer()();
  DateTimeColumn get installedAt => dateTime()();
}

/// Preferences as JSON values.
class Preferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Categories, Books, Chapters, ReadingPositions, Bookmarks, ReadingSessions, ReadRanges, DailyGoals, DailyProgress, //
    Sprints, Checkpoints, AlertnessChecks, BreakEvents, ListeningSessions, Recordings, Assessments, SpeechModels, Preferences,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? driftDatabase(name: 'readzen'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('CREATE INDEX read_ranges_day ON read_ranges (book_id, chapter, date)');
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Overwrite deleted rows so removed notes do not linger in free pages.
      await customStatement('PRAGMA secure_delete = ON');
    },
  );

  // --- Reading progress ---------------------------------------------------

  /// Adds [range] to the text read on [date]; returns how many words are new
  /// for that day. [starts] are the word starts of the whole chapter.
  Future<int> recordRange({
    required int bookId,
    required int chapter,
    required String date,
    required TextSpanRange range,
    required List<int> starts,
  }) => transaction(() async {
    final existing =
        await (select(readRanges)
              ..where((r) => r.bookId.equals(bookId) & r.chapter.equals(chapter) & r.date.equals(date)))
            .get();
    final before = [for (final r in existing) TextSpanRange(r.rangeStart, r.rangeEnd)];
    final after = mergeRanges([...before, range]);
    int total(List<TextSpanRange> l) => l.fold(0, (n, r) => n + wordsInRange(starts, r.start, r.end));
    final added = total(after) - total(before);
    await (delete(readRanges)..where((r) => r.id.isIn([for (final r in existing) r.id]))).go();
    await batch(
      (b) => b.insertAll(readRanges, [
        for (final r in after)
          ReadRangesCompanion.insert(bookId: bookId, chapter: chapter, date: date, rangeStart: r.start, rangeEnd: r.end),
      ]),
    );
    if (added > 0) await addDaily(date, words: added);
    return added;
  });

  Future<void> addDaily(String date, {int words = 0, int seconds = 0}) => customUpdate(
    'INSERT INTO daily_progress (date, words, active_seconds) VALUES (?1, ?2, ?3) '
    'ON CONFLICT(date) DO UPDATE SET words = words + ?2, active_seconds = active_seconds + ?3',
    variables: [Variable(date), Variable(words), Variable(seconds)],
    updates: {dailyProgress},
  );

  Stream<Map<String, DayTotal>> watchDays() => select(dailyProgress).watch().map(
    (rows) => {for (final r in rows) r.date: DayTotal(r.date, r.words, r.activeSeconds)},
  );

  Stream<Map<String, Goal>> watchGoals() => select(dailyGoals).watch().map(
    (rows) => {for (final r in rows) r.effectiveFrom: Goal(GoalMetric.values.byName(r.metric), r.target)},
  );

  Future<void> setGoal(String from, Goal goal) => into(dailyGoals).insertOnConflictUpdate(
    DailyGoalsCompanion.insert(effectiveFrom: from, metric: goal.metric.name, target: goal.target),
  );

  Future<void> savePosition(int bookId, int chapter, int offset, double progress, DateTime now) => transaction(() async {
    await into(readingPositions).insertOnConflictUpdate(
      ReadingPositionsCompanion.insert(bookId: Value(bookId), chapter: chapter, textOffset: offset, updatedAt: now),
    );
    await (update(books)..where((b) => b.id.equals(bookId))).write(
      BooksCompanion(progress: Value(progress.clamp(0, 1).toDouble()), openedAt: Value(now)),
    );
  });

  /// Removes everything about reading behaviour; books, places and notes stay.
  Future<void> deleteHistory() => transaction(() async {
    for (final t in <TableInfo>[
      readingSessions, readRanges, dailyProgress, sprints, checkpoints, alertnessChecks, breakEvents, listeningSessions, //
    ]) {
      await delete(t).go();
    }
  });

  Future<void> deleteAll() => transaction(() async {
    await deleteHistory();
    for (final t in <TableInfo>[
      assessments, recordings, bookmarks, readingPositions, chapters, books, categories, dailyGoals, speechModels, preferences, //
    ]) {
      await delete(t).go();
    }
  });

  /// Breaks left open by a closed app were interrupted, not completed.
  Future<void> closeInterruptedBreaks() =>
      (update(breakEvents)..where((b) => b.endedAt.isNull())).write(const BreakEventsCompanion(status: Value('interrupted')));
}
