import 'package:drift/drift.dart';

import '../../core/database/database.dart';
import '../../core/text/segmentation.dart';
import '../reader/reader_controller.dart' show ReadingMode;
import 'categories.dart';

enum Difficulty { easy, average, demanding }

/// A suggested way to read one book, from its length, sentences and category.
class ReadingStrategy {
  const ReadingStrategy({
    required this.mode,
    required this.difficulty,
    required this.study,
    required this.sessionMinutes,
    required this.sessionsPerDay,
    required this.wordsPerDay,
    required this.days,
  });
  final ReadingMode mode;
  final Difficulty difficulty;
  final bool study;
  final int sessionMinutes;
  final int sessionsPerDay;
  final int wordsPerDay;
  final int days;
}

/// LIX readability: words per sentence plus the share of words longer than six
/// letters. It works for both English and Dutch. Null when it cannot apply.
double? readability(String text) {
  final all = words(text).toList();
  if (all.length < 100) return null;
  // The measure is made for Latin script.
  final latin = RegExp(r'\p{Script=Latin}', unicode: true).allMatches(text).length;
  final letters = RegExp(r'\p{L}', unicode: true).allMatches(text).length;
  if (latin < letters * 0.8) return null;
  final sentences = splitSentences(text).length;
  return all.length / sentences + 100 * all.where((w) => w.length > 6).length / all.length;
}

const _defaultPace = 200;

/// The user's own words per minute, once there is enough reading to tell.
int personalPace(Iterable<ReadingSession> sessions) {
  final used = sessions.where((s) => s.activeSeconds >= 60 && s.estimatedWords > 0);
  final seconds = used.fold(0, (n, s) => n + s.activeSeconds);
  if (seconds < 600) return _defaultPace;
  return (used.fold(0, (n, s) => n + s.estimatedWords) * 60 / seconds).round().clamp(80, 400);
}

/// Null when the book is too short for a plan or already finished.
ReadingStrategy? suggestStrategy({required int totalWords, double progress = 0, double? lix, Genre? genre, int pace = _defaultPace}) {
  final left = (totalWords * (1 - progress)).round();
  if (totalWords < 1000 || left < 200) return null;
  final difficulty = switch (lix) {
    null => Difficulty.average,
    < 35 => Difficulty.easy,
    < 50 => Difficulty.average,
    _ => Difficulty.demanding,
  };
  final study = genre?.isStudy ?? false;
  final (mode, minutes, sessions) = study || difficulty == Difficulty.demanding
      ? (ReadingMode.training, 15, 2)
      : totalWords >= 100000
      ? (ReadingMode.alert, 10, 3) // short sprints keep a long book moving
      : (ReadingMode.zen, 20, 1);
  final speed = pace * switch (difficulty) { Difficulty.easy => 1.0, Difficulty.average => 0.9, Difficulty.demanding => 0.75 };
  final perDay = speed * minutes * sessions;
  return ReadingStrategy(
    mode: mode,
    difficulty: difficulty,
    study: study,
    sessionMinutes: minutes,
    sessionsPerDay: sessions,
    wordsPerDay: ((perDay / 50).round() * 50).clamp(50, 100000),
    days: (left / perDay).ceil(),
  );
}

/// Reads samples from across the book, which is enough to judge its style.
Future<double?> bookReadability(AppDatabase db, int bookId) async {
  final rows = await db
      .customSelect(
        'SELECT substr(content, 1 + length(content) / 3, 4000) AS t FROM chapters '
        'WHERE book_id = ?1 AND word_count > 50 ORDER BY ordinal',
        variables: [Variable(bookId)],
      )
      .get();
  final step = (rows.length / 12).ceil().clamp(1, 1 << 30);
  return readability([for (var i = 0; i < rows.length; i += step) rows[i].read<String>('t')].join('\n'));
}
