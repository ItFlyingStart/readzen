import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../core/settings/focus_settings.dart';
import '../../core/text/segmentation.dart';
import '../library/reading_strategy.dart';

/// How a text is read in an exercise.
enum Exercise { test, goal, preview, guided, faster, gears, skim, recall }

class Lesson {
  Lesson.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      title = j['title'] as String,
      exercise = Exercise.values.byName(j['mode'] as String),
      body = (j['body'] as List).cast(),
      task = j['task'] as String;
  final String id;
  final String title;
  final Exercise exercise;
  final List<String> body;
  final String task;
}

class Question {
  Question.fromJson(Map<String, dynamic> j) : text = j['q'] as String, answers = (j['a'] as List).cast();
  final String text;

  /// The first one is right; shuffle them before showing.
  final List<String> answers;
}

class Passage {
  Passage.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      title = j['title'] as String,
      paragraphs = (j['text'] as List).cast(),
      main = Question.fromJson(j['main'] as Map<String, dynamic>),
      questions = [for (final q in j['questions'] as List) Question.fromJson(q as Map<String, dynamic>)];
  final String id;
  final String title;
  final List<String> paragraphs;
  final Question main;
  final List<Question> questions;
  late final words = paragraphs.fold(0, (n, p) => n + countWords(p));
}

class Course {
  Course.fromJson(Map<String, dynamic> j)
    : lessons = [for (final l in j['lessons'] as List) Lesson.fromJson(l as Map<String, dynamic>)],
      passages = [for (final p in j['passages'] as List) Passage.fromJson(p as Map<String, dynamic>)];
  final List<Lesson> lessons;
  final List<Passage> passages;

  Lesson? lesson(String? id) => lessons.where((l) => l.id == id).firstOrNull;
}

final courseProvider = FutureProvider.family<Course, String>(
  (_, language) async => Course.fromJson(
    jsonDecode(await rootBundle.loadString('assets/course/${language == 'nl' ? 'nl' : 'en'}.json', cache: false)) as Map<String, dynamic>,
  ),
);

/// Faster than this nobody has read the whole text.
const fastestReading = 700;

int wordsPerMinute(int words, Duration time) => time <= Duration.zero ? 0 : (words * 60000 / time.inMilliseconds).round();

/// The text not read yet, otherwise the one read longest ago.
Passage nextPassage(Course course, List<SpeedResult> results) {
  int last(Passage p) => results.lastIndexWhere((r) => r.passage == p.id);
  return course.passages.reduce((a, b) => last(b) < last(a) ? b : a);
}

/// The reader's own speed: the middle one of the last three tests that were
/// understood, otherwise the pace in books.
int ownSpeed(List<SpeedResult> results, Iterable<ReadingSession> sessions) {
  final tests = [
    for (final r in results.reversed)
      if (r.source == 'test' && r.understanding >= 60) r.wpm,
  ].take(3).toList()..sort();
  return tests.isEmpty ? personalPace(sessions) : tests[tests.length ~/ 2].clamp(FocusSettings.minWpm, FocusSettings.maxWpm);
}

/// How the reader judges a round of pace training.
const paceWell = 100, pacePartly = 50, paceHardly = 0;

/// A small step up after good understanding, a larger one down after little.
int nextPace(int wpm, int understanding) => switch (understanding) {
  >= 80 => (wpm * 1.05).ceil(),
  >= 40 => wpm,
  _ => (wpm * 0.9).round(),
}.clamp(FocusSettings.minWpm, FocusSettings.maxWpm);

/// Where to start pace training in a book.
int startPace(int bookId, List<SpeedResult> results, Iterable<ReadingSession> sessions) {
  final last = results.where((r) => r.source == 'pace' && r.bookId == bookId).lastOrNull;
  return last == null ? ownSpeed(results, sessions) : nextPace(last.wpm, last.understanding);
}
