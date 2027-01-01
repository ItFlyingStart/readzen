import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart' hide Alignment;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../engines/assessment/reading_assessment.dart' show Alignment, AssessedWord;
import '../course/speed_card.dart';
import '../goals/goal_rules.dart';
import '../home/home_screen.dart';

/// Average self-rating and count per group. Empty until five ratings exist, and
/// groups with a single rating are left out.
Map<K, (double, int)> alertnessPattern<K extends Object>(List<AlertnessCheck> checks, K? Function(AlertnessCheck) groupOf) {
  if (checks.length < 5) return const {};
  final groups = <K, List<int>>{};
  for (final c in checks) {
    final g = groupOf(c);
    if (g != null) (groups[g] ??= []).add(c.rating);
  }
  return {
    for (final e in groups.entries)
      if (e.value.length >= 2) e.key: (e.value.reduce((a, b) => a + b) / e.value.length, e.value.length),
  };
}

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final n = NumberFormat.decimalPattern(Localizations.localeOf(context).toString());
    final days = ref.watch(daysProvider).value ?? const {};
    final today = ref.watch(todayProvider);
    final week = [for (var i = 6; i >= 0; i--) days[addDays(today.total.date, -i)] ?? DayTotal(addDays(today.total.date, -i), 0, 0)];
    final sessions = [...?ref.watch(sessionsProvider).value]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final paces = [for (final s in sessions) ?pace(s.estimatedWords, s.activeSeconds)].take(10).toList();
    final books = ref.watch(booksProvider).value ?? const [];
    final listened = (ref.watch(listeningProvider).value ?? const []).fold(0, (a, s) => a + s.seconds) ~/ 60;
    final recordings = (ref.watch(recordingsProvider).value ?? const []).length;

    final checks = ref.watch(checkpointsProvider).value ?? const [];
    // Oldest first, so the row reads as a trend.
    final practice = [for (final a in (ref.watch(assessmentsProvider).value ?? const <Assessment>[]).take(3)) ?storedAccuracy(a.result)]
        .reversed;

    Widget stat(IconData icon, String label, String v) => MergeSemantics(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: context.colors.primary),
        title: Text(label),
        trailing: Text(v, style: context.type.titleMedium),
      ),
    );

    return Scaffold(
      appBar: mainAppBar(context, l.progress),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const GoalCard(),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => showAppSheet<void>(context, title: l.dailyGoal, children: [_GoalEditor(today.goal, today.total.date)]),
              icon: const Icon(Icons.tune),
              label: Text(l.editGoal),
            ),
          ),
          const SizedBox(height: 8),
          _WeekCard(week, today.goal),
          const SizedBox(height: 16),
          const SpeedCard(),
          SectionTitle(l.measured),
          stat(Icons.schedule, l.activeMinutesWeek, n.format(week.fold(0, (a, d) => a + d.activeSeconds) ~/ 60)),
          stat(Icons.task_alt, l.booksFinished, n.format(books.where((b) => b.progress >= 0.99).length)),
          stat(Icons.headphones, l.minutesListened, n.format(listened)),
          stat(Icons.mic_none, l.practiceRecordings, n.format(recordings)),
          if (checks.isNotEmpty)
            stat(
              Icons.lightbulb_outline,
              l.recallUnderstood,
              l.countOf(checks.where((c) => c.status == 'understood').length, checks.length),
            ),
          SectionTitle(l.estimated, hint: l.estimateNote),
          stat(Icons.notes, l.wordsWeek, n.format(week.fold(0, (a, d) => a + d.words))),
          stat(Icons.speed, l.averagePace, paces.isEmpty ? '–' : l.wpm((paces.reduce((a, b) => a + b) / paces.length).round())),
          if (practice.isNotEmpty)
            stat(Icons.record_voice_over_outlined, l.practiceTrend, practice.map((a) => '${(a * 100).round()}%').join(' → ')),
          const SizedBox(height: 16),
          const _AlertnessCard(),
        ],
      ),
    );
  }
}

class _WeekCard extends StatelessWidget {
  const _WeekCard(this.week, this.goal);
  final List<DayTotal> week;
  final Goal goal;
  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final locale = Localizations.localeOf(context).toString();
    final n = NumberFormat.decimalPattern(locale);
    final max = week.map(goal.valueOf).fold(goal.target, (a, b) => a > b ? a : b).toDouble();
    String weekday(DayTotal d) => DateFormat.E(locale).format(DateTime.parse(d.date));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(goal.metric == GoalMetric.words ? l.thisWeekWords : l.thisWeekMinutes, style: context.type.titleMedium),
            const SizedBox(height: 16),
            Semantics(
              label: [for (final d in week) '${weekday(d)}: ${n.format(goal.valueOf(d))}'].join(', '),
              child: ExcludeSemantics(
                child: SizedBox(
                  height: 170,
                  child: BarChart(
                    duration: context.reducedMotion ? Duration.zero : const Duration(milliseconds: 200),
                    BarChartData(
                      maxY: max * 1.1,
                      borderData: FlBorderData(show: false),
                      gridData: const FlGridData(show: false),
                      barTouchData: const BarTouchData(enabled: false),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(y: goal.target.toDouble(), color: context.colors.secondary, strokeWidth: 1.5, dashArray: [6, 4]),
                        ],
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        topTitles: const AxisTitles(),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            getTitlesWidget: (x, _) => Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.3,
                                child: Text(weekday(week[x.toInt()]), style: context.type.labelSmall),
                              ),
                            ),
                          ),
                        ),
                      ),
                      barGroups: [
                        for (final (i, d) in week.indexed)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: goal.valueOf(d).toDouble(),
                                width: 14,
                                color: context.colors.primary,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(l.goalLineHint, style: context.type.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _GoalEditor extends ConsumerStatefulWidget {
  const _GoalEditor(this.goal, this.today);
  final Goal goal;
  final String today;
  @override
  ConsumerState<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends ConsumerState<_GoalEditor> {
  late GoalMetric _metric = widget.goal.metric;
  late final _target = TextEditingController(text: '${widget.goal.target}');
  bool _invalid = false;

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  void _choose(GoalMetric m) => setState(() {
    _metric = m;
    _target.text = m == widget.goal.metric ? '${widget.goal.target}' : (m == GoalMetric.words ? '1000' : '15');
  });

  Future<void> _save() async {
    final v = int.tryParse(_target.text.trim());
    if (v == null || v < 1 || v > (_metric == GoalMetric.words ? 200000 : 1440)) return setState(() => _invalid = true);
    await ref.read(dbProvider).setGoal(widget.today, Goal(_metric, v));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(label: Text(l.words), selected: _metric == GoalMetric.words, onSelected: (_) => _choose(GoalMetric.words)),
            ChoiceChip(label: Text(l.minutes), selected: _metric == GoalMetric.minutes, onSelected: (_) => _choose(GoalMetric.minutes)),
          ],
        ),
        TextField(
          controller: _target,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l.target, errorText: _invalid ? l.invalidTarget : null),
        ),
        Text(l.goalFromToday, style: context.type.bodySmall),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}

String ratingLabel(BuildContext context, int rating) => switch (rating) {
  1 => context.l.alertRating,
  2 => context.l.okayRating,
  3 => context.l.sleepyRating,
  _ => context.l.verySleepyRating,
};

class _AlertnessCard extends ConsumerWidget {
  const _AlertnessCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final checks = ref.watch(alertnessProvider).value ?? const [];
    if (checks.isEmpty) return const SizedBox.shrink();
    final db = ref.watch(dbProvider);
    final books = {for (final b in ref.watch(booksProvider).value ?? const <Book>[]) b.id: b.categoryId};
    final categories = {for (final c in ref.watch(categoriesProvider).value ?? const <Category>[]) c.id: c.name};
    final byTime = alertnessPattern<int>(checks, (c) {
      final h = c.createdAt.hour;
      return h < 5 ? 3 : (h < 12 ? 0 : (h < 18 ? 1 : 2));
    });
    final byCategory = alertnessPattern<String>(checks, (c) => categories[books[c.bookId]]);
    final times = [l.morning, l.afternoon, l.evening, l.night];
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString()).add_Hm();
    Widget row(String name, (double, int) v) => MergeSemantics(
      child: ListTile(
        dense: true,
        title: Text(name),
        subtitle: Text(l.ratingsCount(v.$2)),
        trailing: Text(ratingLabel(context, v.$1.round())),
      ),
    );
    void edit(AlertnessCheck c) => showAppSheet<void>(
      context,
      title: l.editRating,
      children: [
        for (var r = 1; r <= 4; r++)
          ListTile(
            title: Text(ratingLabel(context, r)),
            trailing: r == c.rating ? const Icon(Icons.check) : null,
            onTap: () {
              (db.update(db.alertnessChecks)..where((a) => a.id.equals(c.id))).write(AlertnessChecksCompanion(rating: Value(r)));
              Navigator.pop(context);
            },
          ),
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l.alertnessTitle, style: context.type.titleMedium),
            ),
            if (byTime.isEmpty && byCategory.isEmpty)
              Padding(padding: const EdgeInsets.all(16), child: Text(l.alertnessNotEnough))
            else ...[
              for (var i = 0; i < 4; i++)
                if (byTime[i] case final v?) row(times[i], v),
              for (final e in byCategory.entries) row(e.key, e.value),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.alertnessNote, style: context.type.bodySmall),
              ),
            ],
            ExpansionTile(
              title: Text(l.yourRatings),
              children: [
                for (final c in checks.take(50))
                  ListTile(
                    title: Text(ratingLabel(context, c.rating)),
                    subtitle: Text(date.format(c.createdAt)),
                    onTap: () => edit(c),
                    trailing: IconButton(
                      tooltip: l.delete,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => (db.delete(db.alertnessChecks)..where((a) => a.id.equals(c.id))).go(),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Word accuracy in a saved assessment, or null when it cannot be told.
double? storedAccuracy(String result) {
  try {
    final words = (jsonDecode(result) as Map<String, dynamic>)['words'] as List;
    return Alignment([for (final w in words) AssessedWord.fromJson(w as Map<String, dynamic>)], const [], const []).accuracy;
  } catch (_) {
    return null;
  }
}
