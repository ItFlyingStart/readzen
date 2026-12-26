import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../goals/goal_rules.dart';
import '../library/book_cover.dart';
import '../library/library_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final books = ref.watch(booksProvider).value ?? const [];
    final hour = ref.watch(nowProvider)().hour;
    final current = books.where((b) => b.openedAt != null).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(hour < 12 ? l.goodMorning : (hour < 18 ? l.goodAfternoon : l.goodEvening)),
        actions: [
          IconButton(tooltip: l.settings, icon: const Icon(Icons.settings_outlined), onPressed: () => context.push('/settings')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: current == null ? _start(context, ref, books.isEmpty) : _continue(context, current),
          ),
          const SizedBox(height: 16),
          const GoalCard(),
          if (books.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(l.recentBooks, style: context.type.titleMedium),
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: books.length.clamp(0, 10),
                separatorBuilder: (_, _) => const SizedBox(width: 16),
                itemBuilder: (context, i) => Semantics(
                  button: true,
                  label: books[i].title,
                  child: InkWell(onTap: () => context.push('/book/${books[i].id}'), child: BookCover(books[i])),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _start(BuildContext context, WidgetRef ref, bool empty) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(empty ? context.l.welcome : context.l.pickABook, style: context.type.titleLarge),
        Text(empty ? context.l.emptyLibraryHint : context.l.pickABookHint),
        FilledButton.icon(
          onPressed: () => empty ? importMenu(context, ref) : context.go('/library'),
          icon: Icon(empty ? Icons.add : Icons.menu_book),
          label: Text(empty ? context.l.importTitle : context.l.library),
        ),
      ],
    ),
  );

  Widget _continue(BuildContext context, Book book) => InkWell(
    onTap: () => context.push('/book/${book.id}'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        spacing: 16,
        children: [
          SizedBox(width: 92, child: BookCover(book)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(context.l.continueReading, style: context.type.labelLarge?.copyWith(color: context.colors.primary)),
                Text(book.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: context.type.titleMedium),
                Text(context.l.percentRead((book.progress * 100).round()), style: context.type.bodySmall),
                ExcludeSemantics(
                  child: LinearProgressIndicator(value: book.progress, minHeight: 6, borderRadius: BorderRadius.circular(3)),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

String goalText(BuildContext context, Goal goal, DayTotal total) {
  final n = NumberFormat.decimalPattern(Localizations.localeOf(context).toString());
  final value = n.format(goal.valueOf(total)), target = n.format(goal.target);
  return goal.metric == GoalMetric.words ? context.l.wordsOfGoal(value, target) : context.l.minutesOfGoal(value, target);
}

class GoalCard extends ConsumerWidget {
  const GoalCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          spacing: 20,
          children: [
            ExcludeSemantics(
              child: SizedBox.square(
                dimension: 84,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: today.fraction,
                      strokeWidth: 9,
                      strokeCap: StrokeCap.round,
                      backgroundColor: context.colors.outlineVariant,
                    ),
                    Center(
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.3,
                        child: Text('${(today.fraction * 100).floor()}%', style: context.type.titleMedium),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(context.l.dailyGoal, style: context.type.titleMedium),
                  Text(goalText(context, today.goal, today.total)),
                  Text(
                    context.l.streakDays(today.streakDays),
                    style: context.type.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
