import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import 'course.dart';

/// Speed and understanding below each other, on the same moments, so that speed
/// alone never looks like success.
class SpeedCard extends ConsumerStatefulWidget {
  const SpeedCard({super.key});
  @override
  ConsumerState<SpeedCard> createState() => _SpeedCardState();
}

class _SpeedCardState extends ConsumerState<SpeedCard> {
  bool _books = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final all = ref.watch(speedResultsProvider).value ?? const <SpeedResult>[];
    final inBooks = all.where((r) => r.source == 'pace').toList();
    final tests = all.where((r) => r.source == 'test' || r.source == 'lesson').toList();
    final books = inBooks.isNotEmpty && (_books || tests.isEmpty);
    final chosen = books ? inBooks : tests;
    final shown = chosen.sublist(math.max(0, chosen.length - 20));
    final last = shown.lastOrNull;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Semantics(header: true, child: Text(l.speedAndUnderstanding, style: context.type.titleMedium)),
            if (inBooks.isNotEmpty && tests.isNotEmpty)
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(label: Text(l.testsFilter), selected: !books, onSelected: (_) => setState(() => _books = false)),
                  ChoiceChip(label: Text(l.booksFilter), selected: books, onSelected: (_) => setState(() => _books = true)),
                ],
              ),
            if (last == null)
              Text(l.speedCardEmpty)
            else ...[
              _Trend(
                label: l.speed,
                latest: l.wpm(last.wpm),
                values: [for (final r in shown) r.wpm],
                low: (shown.map((r) => r.wpm).reduce(math.min) * 0.08).floor() * 10,
                high: (shown.map((r) => r.wpm).reduce(math.max) * 0.11).ceil() * 10,
                color: context.colors.primary,
              ),
              _Trend(
                label: l.understanding,
                latest: books
                    ? switch (last.understanding) {
                        paceWell => l.paceWell,
                        pacePartly => l.pacePartly,
                        _ => l.paceHardly,
                      }
                    : l.percent(last.understanding),
                values: [for (final r in shown) r.understanding],
                low: 0,
                high: 100,
                color: context.colors.secondary,
              ),
              Text([l.speedCardHint, if (books) l.booksFilterHint].join(' '), style: context.type.bodySmall),
            ],
            FilledButton.tonal(onPressed: () => context.push('/course'), child: Text(l.readingCourse)),
          ],
        ),
      ),
    );
  }
}

class _Trend extends StatelessWidget {
  const _Trend({
    required this.label,
    required this.latest,
    required this.values,
    required this.low,
    required this.high,
    required this.color,
  });
  final String label;
  final String latest;
  final List<int> values;
  final double low;
  final double high;
  final Color color;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(label, style: context.type.bodySmall),
            Text(latest, style: context.type.titleSmall),
          ],
        ),
        Semantics(
          label: values.join(', '),
          child: ExcludeSemantics(
            child: Row(
              spacing: 8,
              children: [
                // What the two lines stand for.
                SizedBox(
                  width: 32,
                  height: 72,
                  child: MediaQuery.withNoTextScaling(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final y in [high, low]) Text('${y.round()}', style: context.type.labelSmall),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SizedBox(
                    height: 72,
                    child: LineChart(
                      duration: Duration.zero,
                      LineChartData(
                        minX: -0.3,
                        maxX: values.length - 0.7,
                        // Room for dots on the edge.
                        minY: low - (high - low) * 0.1,
                        maxY: high + (high - low) * 0.1,
                        borderData: FlBorderData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        lineTouchData: const LineTouchData(enabled: false),
                        gridData: const FlGridData(show: false),
                        extraLinesData: ExtraLinesData(
                          extraLinesOnTop: false,
                          horizontalLines: [
                            for (final y in [low, high]) HorizontalLine(y: y, color: context.colors.outlineVariant, strokeWidth: 1),
                          ],
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: [for (final (i, v) in values.indexed) FlSpot(i.toDouble(), v.toDouble())],
                            color: color,
                            barWidth: 2.5,
                            dotData: FlDotData(
                              getDotPainter: (_, _, _, _) =>
                                  FlDotCirclePainter(radius: 4, color: color, strokeWidth: 2, strokeColor: context.colors.surfaceContainer),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
