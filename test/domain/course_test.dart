import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/database/database.dart';
import 'package:readzen/core/text/segmentation.dart';
import 'package:readzen/features/course/course.dart';

Course _load(String language) =>
    Course.fromJson(jsonDecode(File('assets/course/$language.json').readAsStringSync()) as Map<String, dynamic>);

SpeedResult _result(int id, {String source = 'test', String? passage, int? book, int wpm = 200, int understanding = 80}) =>
    SpeedResult(id: id, source: source, passage: passage, bookId: book, wpm: wpm, understanding: understanding, createdAt: DateTime(2027));

void main() {
  final en = _load('en'), nl = _load('nl');

  test('the course is complete and the same in both languages', () {
    expect([for (final l in nl.lessons) (l.id, l.exercise)], [for (final l in en.lessons) (l.id, l.exercise)]);
    expect([for (final p in nl.passages) p.id], [for (final p in en.passages) p.id]);
    expect({for (final l in en.lessons) l.exercise}, Exercise.values.toSet());
    expect(en.passages.length, greaterThan(en.lessons.length)); // a new text for every lesson
    for (final p in [...en.passages, ...nl.passages]) {
      expect(p.words, inInclusiveRange(190, 260), reason: p.title);
      expect(p.questions, hasLength(5), reason: p.title);
      for (final q in [p.main, ...p.questions]) {
        expect(q.answers.toSet(), hasLength(3), reason: q.text);
      }
      for (final t in p.paragraphs) {
        // Skimming needs something to skip.
        expect(splitSentences(t).first.end, lessThan(t.length * 0.7), reason: t);
      }
    }
    for (final (i, p) in en.passages.indexed) {
      expect(nl.passages[i].paragraphs, hasLength(p.paragraphs.length));
    }
  });

  test('every test gets a new text until all have been read', () {
    final results = <SpeedResult>[];
    for (var i = 0; i < en.passages.length; i++) {
      results.add(_result(i, passage: nextPassage(en, results).id));
    }
    expect({for (final r in results) r.passage}, hasLength(en.passages.length));
    expect(nextPassage(en, results).id, results.first.passage); // the one read longest ago
  });

  test('speed, own speed and the next pace', () {
    expect(wordsPerMinute(230, const Duration(minutes: 1)), 230);
    expect(wordsPerMinute(230, Duration.zero), 0);
    expect(ownSpeed(const [], const []), 200);
    // Tests without understanding, exercises and rounds do not say how fast someone reads.
    final results = [
      _result(1, wpm: 240),
      _result(2, wpm: 600, understanding: 20),
      _result(3, wpm: 300, source: 'lesson'),
      _result(4, wpm: 220),
      _result(5, wpm: 260),
      _result(6, wpm: 280, source: 'pace', book: 7, understanding: paceWell),
    ];
    expect(ownSpeed(results, const []), 240);
    expect(nextPace(200, paceWell), 210);
    expect(nextPace(200, pacePartly), 200);
    expect(nextPace(200, paceHardly), 180);
    expect(nextPace(600, paceWell), 600);
    expect(nextPace(80, paceHardly), 80);
    expect(startPace(7, results, const []), 294);
    expect(startPace(8, results, const []), 240);
  });

  test('an older database keeps its data and gets room for results', () async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final dir = await Directory.systemTemp.createTemp('readzen_db');
    final file = File('${dir.path}/a.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    await db.addDaily('2027-01-01', words: 5);
    await db.customStatement('DROP TABLE speed_results');
    await db.customStatement('PRAGMA user_version = 2');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    expect((await db.select(db.dailyProgress).getSingle()).words, 5);
    await db
        .into(db.speedResults)
        .insert(SpeedResultsCompanion.insert(source: 'test', wpm: 210, understanding: 80, createdAt: DateTime(2027)));
    expect(await db.select(db.speedResults).get(), hasLength(1));
    await db.deleteHistory();
    expect(await db.select(db.speedResults).get(), isEmpty);
    await db.close();
    await dir.delete(recursive: true);
  });
}
