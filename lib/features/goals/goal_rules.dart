enum GoalMetric { words, minutes }

class Goal {
  const Goal(this.metric, this.target);
  static const fallback = Goal(GoalMetric.words, 1000);
  final GoalMetric metric;
  final int target;
  int valueOf(DayTotal d) => metric == GoalMetric.words ? d.words : d.activeSeconds ~/ 60;
  bool isMet(DayTotal d) => valueOf(d) >= target;
}

class DayTotal {
  const DayTotal(this.date, this.words, this.activeSeconds);
  final String date;
  final int words;
  final int activeSeconds;
}

/// Local calendar date, e.g. `2026-01-31`. Stored with every reading range so a
/// later change of timezone never rewrites earlier days.
String localDate(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

/// Calendar arithmetic in UTC so daylight-saving days are never 23 or 25 hours.
String addDays(String date, int days) {
  final d = DateTime.parse('${date}T00:00:00Z').add(Duration(days: days));
  return localDate(d);
}

/// The goal in force on [date]; [goals] maps effective date to goal.
Goal goalOn(String date, Map<String, Goal> goals) {
  Goal? best;
  var bestDate = '';
  goals.forEach((from, g) {
    if (from.compareTo(date) <= 0 && from.compareTo(bestDate) >= 0) {
      best = g;
      bestDate = from;
    }
  });
  return best ?? Goal.fallback;
}

/// Consecutive days meeting that day's goal. Today only adds to the streak; an
/// unfinished today does not break it.
int streak(String today, Map<String, DayTotal> days, Map<String, Goal> goals) {
  bool met(String d) => days[d] != null && goalOn(d, goals).isMet(days[d]!);
  var n = met(today) ? 1 : 0;
  var d = addDays(today, -1);
  while (met(d)) {
    n++;
    d = addDays(d, -1);
  }
  return n;
}

/// Words per minute, or null when the session is too short to be meaningful.
double? pace(int words, int activeSeconds, {int minSeconds = 120}) =>
    activeSeconds < minSeconds || words == 0 ? null : words * 60 / activeSeconds;
