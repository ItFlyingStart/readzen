import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import '../reader/reader_controller.dart' show ReadingMode;
import '../reader/reader_sheets.dart' show modeIcon, modeName;
import 'categories.dart';
import 'reading_strategy.dart';

final _lixProvider = FutureProvider.autoDispose.family<double?, int>((ref, id) => bookReadability(ref.watch(dbProvider), id));

/// The suggestion for a book, or null when it is too short to plan.
final strategyProvider = Provider.autoDispose.family<AsyncValue<ReadingStrategy?>, int>((ref, id) {
  final book = (ref.watch(booksProvider).value ?? const <Book>[]).where((b) => b.id == id).firstOrNull;
  final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
  final pace = personalPace(ref.watch(sessionsProvider).value ?? const []);
  return ref.watch(_lixProvider(id)).whenData((lix) {
    if (book == null) return null;
    final category = categories.where((c) => c.id == book.categoryId).firstOrNull;
    return suggestStrategy(
      totalWords: book.totalWords,
      progress: book.progress,
      lix: lix,
      genre: category == null ? null : genreOf(category.name),
      pace: pace,
    );
  });
});

String strategySummary(BuildContext context, ReadingStrategy s) =>
    context.l.strategySummary(modeName(context, s.mode), s.sessionsPerDay, s.sessionMinutes, s.days);

Future<void> useStrategy(WidgetRef ref, int bookId, ReadingStrategy s) async {
  final db = ref.read(dbProvider);
  await (db.update(db.books)..where((b) => b.id.equals(bookId))).write(BooksCompanion(mode: Value(s.mode.name)));
  await ref.read(prefsProvider.notifier).put('strategy:$bookId', s.sessionMinutes);
}

/// Shows the suggestion. [onUse] lets an open reader switch mode itself.
Future<void> showStrategy(BuildContext context, int bookId, {Future<void> Function(ReadingMode)? onUse}) =>
    showAppSheet<void>(context, title: context.l.strategy, children: [_StrategyPanel(bookId, onUse)]);

class _StrategyPanel extends ConsumerWidget {
  const _StrategyPanel(this.bookId, this.onUse);
  final int bookId;
  final Future<void> Function(ReadingMode)? onUse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final value = ref.watch(strategyProvider(bookId));
    if (value.isLoading) return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
    final s = value.value;
    if (s == null) return Text(l.strategyNone);
    Widget row(IconData icon, String title, String? body) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: context.colors.primary),
      title: Text(title),
      subtitle: body == null ? null : Text(body),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(modeIcon(s.mode), '${l.readingMode}: ${modeName(context, s.mode)}', switch (s.mode) {
          ReadingMode.training => s.study ? l.strategyWhyStudy : l.strategyWhyDemanding,
          ReadingMode.alert => l.strategyWhyLong,
          ReadingMode.zen => l.strategyWhyZen,
        }),
        row(Icons.timer_outlined, l.strategySessions(s.sessionsPerDay, s.sessionMinutes), l.strategyWords(s.wordsPerDay)),
        row(Icons.event_available_outlined, l.strategyDays(s.days), null),
        row(Icons.text_snippet_outlined, switch (s.difficulty) {
          Difficulty.easy => l.difficultyEasy,
          Difficulty.average => l.difficultyAverage,
          Difficulty.demanding => l.difficultyDemanding,
        }, null),
        Text(l.strategyNote, style: context.type.bodySmall),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () async {
            final navigator = Navigator.of(context);
            await useStrategy(ref, bookId, s);
            await onUse?.call(s.mode);
            navigator.pop();
          },
          child: Text(l.useStrategy),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.notNow)),
      ],
    );
  }
}
