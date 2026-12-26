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
import '../zen/retreats.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final books = ref.watch(booksProvider).value ?? const [];
    final hour = ref.watch(nowProvider)().hour;
    final current = books.where((b) => b.openedAt != null).firstOrNull;
    final practise = current ?? books.firstOrNull;
    return Scaffold(
      appBar: mainAppBar(
        context,
        hour < 12 ? l.goodMorning : (hour < 18 ? l.goodAfternoon : l.goodEvening),
        actions: [IconButton(tooltip: l.settings, icon: const Icon(Icons.settings_outlined), onPressed: () => context.push('/settings'))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          current == null ? _start(context, ref, books.isEmpty) : _continue(context, current),
          const SizedBox(height: 16),
          const GoalCard(),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, box) {
              final beside = box.maxWidth / MediaQuery.textScalerOf(context).scale(1) > 300;
              final width = beside ? (box.maxWidth - 12) / 2 : box.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _Action(width, Icons.spa_outlined, l.zenMoment, () => context.push('/retreat/${Retreat.featured.id}')),
                  if (practise != null)
                    _Action(width, Icons.record_voice_over_outlined, l.practiseAloud, () => context.push('/book/${practise.id}?speak=1')),
                ],
              );
            },
          ),
          if (books.length > 1) ...[
            SectionTitle(l.recentBooks),
            SizedBox(
              height: 168,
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

  Widget _start(BuildContext context, WidgetRef ref, bool empty) => PhotoHero(
    scene: RetreatImage(Retreat.featured.card),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Headline(empty ? context.l.welcome : context.l.pickABook, style: context.type.headlineSmall?.copyWith(color: Tokens.text)),
        Text(empty ? context.l.emptyLibraryHint : context.l.pickABookHint, style: context.type.bodyMedium?.copyWith(color: Tokens.text)),
        const SizedBox(height: 4),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: Tokens.primary, foregroundColor: Tokens.onPrimary),
          onPressed: () => empty ? importMenu(context, ref) : context.go('/library'),
          icon: Icon(empty ? Icons.add : Icons.menu_book),
          label: Text(empty ? context.l.importTitle : context.l.library),
        ),
      ],
    ),
  );

  Widget _continue(BuildContext context, Book book) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.push('/book/${book.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 20,
          children: [
            SizedBox(width: 116, child: BookCover(book)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text(context.l.continueReading, style: context.type.labelLarge?.copyWith(color: context.colors.primary)),
                  Text(book.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: context.type.titleLarge),
                  if (book.author.isNotEmpty)
                    Text(book.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.bodySmall),
                  const SizedBox(height: 4),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(value: book.progress, minHeight: 4, borderRadius: BorderRadius.circular(2)),
                  ),
                  Text(context.l.percentRead((book.progress * 100).round()), style: context.type.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.width, this.icon, this.label, this.onTap);
  final double width;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: SizedBox(
        width: width,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Icon(icon, color: context.colors.primary),
                  Text(label, style: context.type.titleSmall),
                ],
              ),
            ),
          ),
        ),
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
                dimension: 72,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: today.fraction,
                      strokeWidth: 6,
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
