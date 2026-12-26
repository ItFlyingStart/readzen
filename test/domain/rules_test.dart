import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/text/segmentation.dart';
import 'package:readzen/engines/assessment/reading_assessment.dart';
import 'package:readzen/features/alert/sprint.dart';
import 'package:readzen/features/goals/active_reading_clock.dart';
import 'package:readzen/features/goals/goal_rules.dart';
import 'package:readzen/features/goals/reading_tracker.dart';
import 'package:readzen/features/zen/break_reminder.dart';

const s = Duration(seconds: 1);

void main() {
  group('active clock', () {
    late Duration now;
    late ActiveReadingClock c;
    setUp(() {
      now = Duration.zero;
      c = ActiveReadingClock(() => now, inactivity: s * 60);
    });

    test('needs every pause lifted', () {
      now = s * 5;
      expect(c.elapsed, Duration.zero);
      c.start();
      now = s * 15;
      c.pause('background');
      c.pause('break');
      now = s * 100;
      c.resume('background');
      expect(c.elapsed, s * 10);
      c.resume('break');
      now = s * 110;
      expect(c.elapsed, s * 20);
    });

    test('stops after inactivity and does not credit the gap', () {
      c.start();
      now = s * 500;
      expect(c.elapsed, s * 60);
      c.activity();
      now = s * 510;
      expect(c.elapsed, s * 70);
    });
  });

  group('tracker', () {
    // 100 words of 5 characters, 10 words per line.
    final starts = [for (var i = 0; i < 100; i++) i * 5];
    TextSpanRange line(int i) => TextSpanRange(i * 50, (i + 1) * 50);
    late Duration now;
    late List<TextSpanRange> read;
    late ReadingTracker t;
    setUp(() {
      now = Duration.zero;
      read = [];
      t = ReadingTracker(activeTime: () => now, onRead: (r, _) => read.add(r))..openChapter(starts);
    });

    test('credits lines the lens moves through at reading pace', () {
      t.lensAt(line(0), sequential: false);
      for (var i = 1; i < 4; i++) {
        now += s * 3;
        t.lensAt(line(i), sequential: true);
      }
      expect(read, [line(0), line(1), line(2)]);
    });

    test('ignores jumps and impossible speed', () {
      t.lensAt(line(0), sequential: false);
      now += s * 3;
      t.lensAt(line(7), sequential: false);
      for (var i = 8; i < 10; i++) {
        t.lensAt(line(i), sequential: true);
      }
      expect(read, isEmpty);
    });

    test('waiting once does not pay for a fast run', () {
      t.lensAt(line(0), sequential: false);
      now += s * 600;
      for (var i = 1; i < 10; i++) {
        t.lensAt(line(i), sequential: true);
      }
      expect(read.length, lessThanOrEqualTo(4));
    });

    test('free scrolling credits text that was on screen long enough', () {
      t.visible(TextSpanRange(line(0).start, line(4).end));
      now += s * 5;
      t.visible(TextSpanRange(line(2).start, line(6).end));
      expect(read, [TextSpanRange(line(0).start, line(1).end)]);
      t.visible(TextSpanRange(line(6).start, line(9).end));
      expect(read, hasLength(1));
      now += s * 10;
      t.finish();
      expect(read.last, TextSpanRange(line(6).start, line(9).end));
    });
  });

  group('goals', () {
    DayTotal d(String x, int w) => DayTotal(x, w, 0);
    test('goal changes never alter earlier days', () {
      final goals = {'2026-01-01': const Goal(GoalMetric.words, 100), '2026-01-10': const Goal(GoalMetric.words, 500)};
      expect(goalOn('2025-12-31', goals).target, 1000);
      expect(goalOn('2026-01-09', goals).target, 100);
      expect(goalOn('2026-01-10', goals).target, 500);
    });
    test('streak survives an unfinished today and daylight saving', () {
      final goals = {'2026-01-01': const Goal(GoalMetric.words, 100)};
      final days = {for (final x in ['2026-03-27', '2026-03-28', '2026-03-29', '2026-03-30']) x: d(x, 100)};
      expect(streak('2026-03-31', days, goals), 4);
      days['2026-03-31'] = d('2026-03-31', 100);
      expect(streak('2026-03-31', days, goals), 5);
      expect(streak('2026-04-02', days, goals), 0);
    });
    test('calendar dates', () {
      expect(addDays('2026-03-01', -1), '2026-02-28');
      expect(addDays('2026-10-25', 1), '2026-10-26');
      expect(localDate(DateTime(2026, 1, 5, 23, 59)), '2026-01-05');
    });
    test('short sessions have no pace', () {
      expect(pace(500, 60), isNull);
      expect(pace(600, 180), 200);
    });
  });

  group('sprint', () {
    test('only advances while running and completes once', () {
      final x = Sprint()..start(time: s * 10);
      expect(x.advance(time: s * 4), isFalse);
      x.pause();
      expect(x.advance(time: s * 100), isFalse);
      expect(x.remaining, s * 6);
      x.resume();
      expect(x.advance(time: s * 7), isTrue);
      expect((x.state, x.elapsed), (SprintState.completed, s * 10));
      expect(x.advance(time: s), isFalse);
    });
    test('comes back paused', () {
      final x = Sprint()..start(words: 100);
      x.advance(words: 40);
      final y = Sprint.restore(x.toJson());
      expect((y.state, y.words, y.targetWords), (SprintState.paused, 40, 100));
    });
    test('checkpoints wait for a sentence end and never stack', () {
      final c = CheckpointScheduler(10);
      expect(c.onRead(12, sentenceEnded: false), isFalse);
      expect(c.onRead(1, sentenceEnded: true), isTrue);
      expect(c.onRead(50, sentenceEnded: true), isFalse);
      c.close();
      expect(c.onRead(9, sentenceEnded: true), isFalse);
      expect(c.onRead(1, sentenceEnded: true), isTrue);
      c
        ..close()
        ..interval = 0;
      expect(c.onRead(999, sentenceEnded: true), isFalse);
    });
  });

  test('break reminder fires once, snoozes, and can be disabled', () {
    final r = BreakReminder(enabled: true, interval: s * 1200);
    expect(r.onActive(Duration.zero), isFalse);
    expect(r.onActive(s * 1199), isFalse);
    expect(r.onActive(s * 1200), isTrue);
    expect(r.onActive(s * 1300), isFalse);
    r.snooze(s * 1300);
    expect(r.onActive(s * 1599), isFalse);
    expect(r.onActive(s * 1600), isTrue);
    r.completed(s * 1600);
    expect(r.onActive(s * 2799), isFalse);
    r.enabled = false;
    expect(r.onActive(s * 9999), isFalse);
  });

  test('break timer pauses', () {
    var now = Duration.zero;
    final t = BreakTimer(s * 20, () => now)..start();
    now = s * 5;
    t.pause();
    now = s * 50;
    expect(t.remaining, s * 15);
    t.start();
    now = s * 65;
    expect(t.done, isTrue);
  });

  group('assessment', () {
    List<String> kinds(Alignment a) => [for (final w in a.words) w.result.name];
    test('marks omissions, substitutions, repetitions and near misses', () {
      final a = alignWords('The river reflected the distant mountains.', 'the river the river reflected a distant mountain');
      expect(kinds(a), ['match', 'match', 'match', 'substituted', 'match', 'uncertain']);
      expect(a.repeated, ['the', 'river']);
      expect(a.accuracy, closeTo(4 / 5, 0.001));
    });
    test('traces every word back to the reference', () {
      const ref = "Zo'n huis, zei hij.";
      final a = alignWords(ref, 'zon huis hij');
      expect([for (final w in a.words) ref.substring(w.range.start, w.range.end)], ["Zo'n", 'huis', 'zei', 'hij']);
      expect(kinds(a), ['match', 'match', 'omitted', 'match']);
    });
    test('numbers are uncertain, silence is all omitted', () {
      expect(kinds(alignWords('three cats', '3 cats')), ['uncertain', 'match']);
      expect(alignWords('one two', '').count(WordResult.omitted), 2);
      expect(alignWords('', 'x').accuracy, isNull);
    });

    Float32List tone(List<(double, bool)> parts) {
      final rnd = math.Random(1);
      return Float32List.fromList([
        for (final (sec, on) in parts)
          for (var i = 0; i < sec * 16000; i++) on ? 0.3 * math.sin(i * 0.1) : (rnd.nextDouble() - 0.5) * 0.002,
      ]);
    }

    test('finds pauses and splits long audio inside them', () {
      final a = detectSpeech(tone([(0.5, false), (2, true), (1, false), (2, true), (0.5, false)]), 16000);
      expect(a.speech, hasLength(2));
      expect(a.pauses.single, closeTo(1, 0.05));
      final cuts = splitForRecognizer(a, 6 * 16000, 16000, maxSeconds: 4);
      expect(cuts.first.$2 / 16000, closeTo(3, 0.05));
      expect(cuts.last.$2, 6 * 16000);
    });
    test('silence and short clips are reported as limitations', () {
      final a = detectSpeech(tone([(1, false)]), 16000);
      expect(assess('one two three', '', a).limitations, {Limitation.noSpeech, Limitation.shortClip});
      expect(detectSpeech(Float32List(0), 16000).speech, isEmpty);
    });
  });
}
