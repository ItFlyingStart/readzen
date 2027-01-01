import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/settings/focus_settings.dart';
import '../../core/theme/app_theme.dart';
import '../narration/narration_bar.dart';
import '../progress/progress_screen.dart';
import 'reader_controller.dart';

/// Page colours. Applies to all books, unless this book has its own appearance.
class PaletteChoice extends ConsumerWidget {
  const PaletteChoice({super.key, required this.bookId});
  final int bookId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final selected = prefs.reader(bookId).palette;
    return Wrap(
      spacing: 8,
      children: [
        for (final (key, name) in [
          ('midnight', l.themeMidnight),
          ('paper', l.themePaper),
          ('bright', l.themeBright),
          ('warm', l.themeWarm),
          ('contrast', l.themeContrast),
        ])
          ChoiceChip(
            avatar: CircleAvatar(
              backgroundColor: ReaderPalette.of(key).background,
              child: Text('A', style: TextStyle(color: ReaderPalette.of(key).text, fontSize: 12)),
            ),
            label: Text(name),
            selected: selected == key,
            onSelected: (_) => ref.read(prefsProvider.notifier).put(prefs.hasOwnReader(bookId) ? 'reader:$bookId' : 'reader', {
              ...prefs.readerJson(bookId),
              'palette': key,
            }),
          ),
      ],
    );
  }
}

/// Typography and colours.
class ReaderSettingsPanel extends ConsumerWidget {
  const ReaderSettingsPanel({super.key, required this.bookId});
  final int bookId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final notifier = ref.read(prefsProvider.notifier);
    final s = prefs.reader(bookId);
    final own = prefs.hasOwnReader(bookId);
    void set(String key, Object value) => notifier.put(own ? 'reader:$bookId' : 'reader', {...prefs.readerJson(bookId), key: value});
    Widget toggle(String label, bool value, ValueChanged<bool> on, [String? hint]) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: hint == null ? null : Text(hint),
      value: value,
      onChanged: on,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PaletteChoice(bookId: bookId),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(label: Text(l.serif), selected: s.serif, onSelected: (_) => set('serif', true)),
            ChoiceChip(label: Text(l.sans), selected: !s.serif, onSelected: (_) => set('serif', false)),
          ],
        ),
        const SizedBox(height: 8),
        LabeledSlider(
          label: l.fontSize,
          value: s.fontSize,
          min: 12,
          max: 40,
          divisions: 28, //
          format: (v) => '${v.round()}',
          onChanged: (v) => set('fontSize', v),
        ),
        LabeledSlider(
          label: l.lineSpacing,
          value: s.lineHeight,
          min: 1.2,
          max: 2.4,
          divisions: 12, //
          format: (v) => v.toStringAsFixed(1),
          onChanged: (v) => set('lineHeight', v),
        ),
        LabeledSlider(
          label: l.margins,
          value: s.margin,
          min: 12,
          max: 60,
          divisions: 12, //
          format: (v) => '${v.round()}',
          onChanged: (v) => set('margin', v),
        ),
        const Divider(),
        toggle(l.edgeTurns, prefs.edgeTurns, (v) => notifier.put('edgeTurns', v)),
        toggle(l.volumeTurns, prefs.volumeTurns, (v) => notifier.put('volumeTurns', v)),
        const Divider(),
        toggle(l.onlyThisBook, own, (v) => notifier.put('reader:$bookId', v ? {...prefs.readerJson(bookId)} : null), l.onlyThisBookHint),
      ],
    );
  }
}

/// Name of the chapter that part [index] of the book belongs to.
String chapterName(BuildContext context, ReaderController c, int index) {
  final entry = c.entryOf(index);
  if (entry == null) return context.l.bookStart;
  return c.chapters[entry].title ?? context.l.chapterN(entry + 1);
}

/// Chapters and bookmarks.
class ContentsPanel extends ConsumerWidget {
  const ContentsPanel({super.key, required this.controller});
  final ReaderController controller;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final db = ref.watch(dbProvider);
    final c = controller;
    void open(int chapter, int offset) {
      Navigator.pop(context);
      c.goTo(chapter, offset, remember: true);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StreamBuilder<List<Bookmark>>(
          stream:
              (db.select(db.bookmarks)
                    ..where((b) => b.bookId.equals(c.book.id))
                    ..orderBy([(b) => OrderingTerm(expression: b.chapter), (b) => OrderingTerm(expression: b.textOffset)]))
                  .watch(),
          builder: (context, snapshot) {
            final marks = snapshot.data ?? const [];
            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l.bookmarksCount(marks.length)),
              initiallyExpanded: marks.isNotEmpty && marks.length < 6,
              children: [
                for (final b in marks)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(b.excerpt, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: b.note.isEmpty ? null : Text(b.note),
                    onTap: () => open(b.chapter, b.textOffset),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(tooltip: l.editNote, icon: const Icon(Icons.edit_note), onPressed: () => editNote(context, db, b)),
                        IconButton(
                          tooltip: l.delete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => (db.delete(db.bookmarks)..where((x) => x.id.equals(b.id))).go(),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        ValueListenableBuilder(
          valueListenable: c.highlights,
          builder: (context, all, _) {
            if (all.isEmpty) return const SizedBox.shrink();
            final sorted = [...all]
              ..sort((a, b) => a.chapter == b.chapter ? a.rangeStart.compareTo(b.rangeStart) : a.chapter.compareTo(b.chapter));
            return ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(l.highlightsCount(all.length)),
              children: [
                for (final h in sorted)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(h.excerpt.replaceAll('\n', ' '), maxLines: 3, overflow: TextOverflow.ellipsis),
                    subtitle: h.note.isEmpty ? null : Text(h.note),
                    onTap: () => open(h.chapter, h.rangeStart),
                  ),
              ],
            );
          },
        ),
        const Divider(),
        // Pages without a name, such as the cover, belong to the entry before them.
        for (final i in [
          if (c.entryOf(0) == null) 0,
          for (var i = 0; i < c.chapters.length; i++)
            if (c.entryOf(i) == i) i,
        ])
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(chapterName(context, c, i)),
            selected: i == (c.entryOf(c.chapter!.index) ?? 0),
            trailing: i == (c.entryOf(c.chapter!.index) ?? 0) ? const Icon(Icons.menu_book, size: 20) : null,
            onTap: () => open(i, 0),
          ),
      ],
    );
  }
}

Future<void> editNote(BuildContext context, AppDatabase db, Bookmark b) => showDialog<void>(
  context: context,
  builder: (context) => _TextDialog(
    title: context.l.note,
    initial: b.note,
    onSave: (v) => (db.update(db.bookmarks)..where((x) => x.id.equals(b.id))).write(BookmarksCompanion(note: Value(v))),
  ),
);

Future<void> editHighlightNote(BuildContext context, AppDatabase db, Highlight h) => showDialog<void>(
  context: context,
  builder: (context) => _TextDialog(
    title: context.l.note,
    initial: h.note,
    onSave: (v) => (db.update(db.highlights)..where((x) => x.id.equals(h.id))).write(HighlightsCompanion(note: Value(v))),
  ),
);

class _TextDialog extends StatefulWidget {
  const _TextDialog({required this.title, required this.initial, required this.onSave});
  final String title;
  final String initial;
  final void Function(String) onSave;
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _text = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(controller: _text, autofocus: true, minLines: 2, maxLines: 6),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.cancel)),
      FilledButton(
        onPressed: () {
          widget.onSave(_text.text.trim());
          Navigator.pop(context);
        },
        child: Text(context.l.save),
      ),
    ],
  );
}

/// How simple an explanation should be. Pops with the question for the other app.
class ExplainPanel extends StatelessWidget {
  const ExplainPanel({super.key});
  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (icon, label, question) in [
          (Icons.child_care, l.explainAge(5), l.explainAgeQuestion(5)),
          (Icons.school_outlined, l.explainAge(12), l.explainAgeQuestion(12)),
          (Icons.notes, l.explainPlain, l.explainPlainQuestion),
        ])
          ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon), title: Text(label), onTap: () => Navigator.pop(context, question)),
        const SizedBox(height: 8),
        Text(l.explainHint, style: context.type.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
      ],
    );
  }
}

/// Zen, Alert or Training. Pops with the chosen mode.
class ModePanel extends StatelessWidget {
  const ModePanel({super.key, required this.current});
  final ReadingMode current;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final m in ReadingMode.values)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(modeIcon(m)),
          title: Text(modeName(context, m)),
          subtitle: Text(switch (m) {
            ReadingMode.zen => context.l.zenModeHint,
            ReadingMode.alert => context.l.alertModeHint,
            ReadingMode.training => context.l.trainingModeHint,
          }),
          selected: m == current,
          trailing: m == current ? const Icon(Icons.check) : null,
          onTap: () => Navigator.pop(context, m),
        ),
    ],
  );
}

IconData modeIcon(ReadingMode m) => switch (m) {
  ReadingMode.zen => Icons.nightlight_outlined,
  ReadingMode.alert => Icons.wb_sunny_outlined,
  ReadingMode.training => Icons.track_changes,
};

String modeName(BuildContext context, ReadingMode m) => switch (m) {
  ReadingMode.zen => context.l.zen,
  ReadingMode.alert => context.l.alertMode,
  ReadingMode.training => context.l.trainingMode,
};

/// Pops with minutes or words to read.
class SprintPanel extends ConsumerWidget {
  const SprintPanel({super.key, this.suggested});

  /// Minutes from the reading strategy in use.
  final int? suggested;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final checkpoint = ref.watch(prefsProvider).checkpointWords;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Text(l.sprintHint),
        Text(l.byTime, style: context.type.titleSmall),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final m in [3, 5, 10, 15, 20, 30])
              FilledButton.tonal(
                style: m == suggested ? FilledButton.styleFrom(side: BorderSide(color: context.colors.primary, width: 2)) : null,
                onPressed: () => Navigator.pop(context, (minutes: m as int?, words: null as int?)),
                child: Text(m == suggested ? l.suggestedMinutes(m) : l.minutesShort(m)),
              ),
          ],
        ),
        Text(l.byWords, style: context.type.titleSmall),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final w in [250, 500, 1000])
              FilledButton.tonal(
                onPressed: () => Navigator.pop(context, (minutes: null as int?, words: w as int?)),
                child: Text(l.wordsCount(w)),
              ),
          ],
        ),
        CheckpointChoice(value: checkpoint),
      ],
    );
  }
}

/// Chooses pace and length of a round. Pops with both, or null.
class PacePanel extends StatefulWidget {
  const PacePanel({super.key, required this.wpm, this.minutes = 3});
  final int wpm;
  final int minutes;
  @override
  State<PacePanel> createState() => _PacePanelState();
}

class _PacePanelState extends State<PacePanel> {
  late int _wpm = widget.wpm;
  late int _minutes = widget.minutes;

  void _change(int by) => setState(() => _wpm = (_wpm + by).clamp(FocusSettings.minWpm, FocusSettings.maxWpm));

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(l.paceTrainingHint),
        Text(l.paceStart, style: context.type.titleSmall),
        Row(
          children: [
            IconButton.filledTonal(tooltip: l.paceSlower, onPressed: () => _change(-10), icon: const Icon(Icons.remove)),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(l.wpm(_wpm), textAlign: TextAlign.center, style: context.type.titleMedium),
              ),
            ),
            IconButton.filledTonal(tooltip: l.paceFaster, onPressed: () => _change(10), icon: const Icon(Icons.add)),
          ],
        ),
        Text(l.roundLength, style: context.type.titleSmall),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final m in [2, 3, 5, 10])
              ChoiceChip(label: Text(l.minutesShort(m)), selected: m == _minutes, onSelected: (_) => setState(() => _minutes = m)),
          ],
        ),
        FilledButton(onPressed: () => Navigator.pop(context, (wpm: _wpm, minutes: _minutes)), child: Text(l.startRound)),
      ],
    );
  }
}

class CheckpointChoice extends ConsumerWidget {
  const CheckpointChoice({super.key, required this.value});
  final int value;
  @override
  Widget build(BuildContext context, WidgetRef ref) => DropdownButtonFormField<int>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: context.l.checkpointEvery),
    items: [
      DropdownMenuItem(value: 0, child: Text(context.l.off)),
      for (final w in [250, 500, 1000, 2000]) DropdownMenuItem(value: w, child: Text(context.l.wordsCount(w))),
    ],
    onChanged: (v) => ref.read(prefsProvider.notifier).put('checkpointWords', v),
  );
}

/// Recall prompt. Pops with a status and note, or null when skipped.
class CheckpointPanel extends StatefulWidget {
  const CheckpointPanel({super.key});
  @override
  State<CheckpointPanel> createState() => _CheckpointPanelState();
}

class _CheckpointPanelState extends State<CheckpointPanel> {
  final _note = TextEditingController();
  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _done(String status) => Navigator.pop(context, (status: status, note: _note.text.trim()));

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      Text(context.l.checkpointPrompt),
      TextField(
        controller: _note,
        minLines: 2,
        maxLines: 5,
        decoration: InputDecoration(labelText: context.l.noteOptional),
      ),
      Wrap(
        spacing: 8,
        children: [
          FilledButton(onPressed: () => _done('understood'), child: Text(context.l.understood)),
          FilledButton.tonal(onPressed: () => _done('unsure'), child: Text(context.l.unsure)),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.skip)),
        ],
      ),
    ],
  );
}

/// Self-reported alertness. Pops with 1–4, or null when dismissed.
class AlertnessPanel extends StatelessWidget {
  const AlertnessPanel({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Text(context.l.alertnessHint),
      for (var r = 1; r <= 4; r++) FilledButton.tonal(onPressed: () => Navigator.pop(context, r), child: Text(ratingLabel(context, r))),
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.skip)),
    ],
  );
}
