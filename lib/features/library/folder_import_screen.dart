import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import 'categories.dart';
import 'folder_import.dart';
import 'library_screen.dart';
import 'reading_strategy.dart';
import 'strategy_sheet.dart';

String genreLabel(BuildContext context, Genre g) {
  final l = context.l;
  return switch (g) {
    Genre.scienceFiction => l.genreScienceFiction,
    Genre.fantasy => l.genreFantasy,
    Genre.mystery => l.genreMystery,
    Genre.romance => l.genreRomance,
    Genre.children => l.genreChildren,
    Genre.poetry => l.genrePoetry,
    Genre.fiction => l.genreFiction,
    Genre.biography => l.genreBiography,
    Genre.history => l.genreHistory,
    Genre.philosophy => l.genrePhilosophy,
    Genre.religion => l.genreReligion,
    Genre.health => l.genreHealth,
    Genre.selfHelp => l.genreSelfHelp,
    Genre.business => l.genreBusiness,
    Genre.technology => l.genreTechnology,
    Genre.science => l.genreScience,
    Genre.cooking => l.genreCooking,
    Genre.travel => l.genreTravel,
    Genre.languages => l.genreLanguages,
    Genre.art => l.genreArt,
  };
}

Future<void> importFolder(BuildContext context, WidgetRef ref) async {
  final l = context.l;
  final PickedFolder? folder;
  try {
    folder = await ref.read(folderAccessProvider).pick();
  } catch (_) {
    if (context.mounted) await showProblem(context, l.importFailed, l.folderFailed);
    return;
  }
  if (folder == null || !context.mounted) return;
  if (folder.files.isEmpty) return showProblem(context, l.importFolder, l.folderEmpty);
  final picked = folder;
  await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => FolderImportScreen(picked)));
}

/// Choose the files, follow the import, then review what was made of it.
class FolderImportScreen extends ConsumerStatefulWidget {
  const FolderImportScreen(this.folder, {super.key});
  final PickedFolder folder;
  @override
  ConsumerState<FolderImportScreen> createState() => _FolderImportScreenState();
}

class _FolderImportScreenState extends ConsumerState<FolderImportScreen> {
  late final _chosen = {...widget.folder.files};
  FolderImporter? _importer;
  FolderImportReport? _report;
  int _done = 0;
  int _total = 0;
  String _current = '';
  bool _stopping = false;

  Future<void> _start() async {
    // Read now, so changing the app language cannot mix category names.
    final names = {for (final g in Genre.values) g: genreLabel(context, g)};
    final files = [
      for (final f in widget.folder.files)
        if (_chosen.contains(f)) f,
    ];
    final importer = FolderImporter(
      access: ref.read(folderAccessProvider),
      repository: ref.read(bookRepositoryProvider),
      storage: ref.read(storageProvider),
      genreName: (g) => names[g]!,
      other: context.l.categoryOther,
    );
    setState(() {
      _importer = importer;
      _total = files.length;
    });
    final report = await importer.run(widget.folder, files, (done, f) {
      if (!mounted) return;
      setState(() {
        _done = done;
        _current = f.name;
      });
    });
    if (mounted) setState(() => _report = report);
  }

  Future<void> _useAll(List<int> ids) async {
    for (final id in ids) {
      final s = ref.read(strategyProvider(id)).value ?? await _strategy(id);
      if (s != null && mounted) await useStrategy(ref, id, s);
    }
    if (mounted) toast(context, context.l.strategiesUsed);
  }

  /// Rows that were never scrolled into view have no suggestion yet.
  Future<ReadingStrategy?> _strategy(int id) async {
    final sub = ref.listenManual(strategyProvider(id), (_, _) {});
    try {
      while (mounted && sub.read().isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      return sub.read().value;
    } finally {
      sub.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final running = _importer != null && _report == null;
    return PopScope(
      canPop: !running,
      child: Scaffold(
        appBar: AppBar(title: Text(_report == null ? l.importFolder : l.importDone), automaticallyImplyLeading: !running),
        body: SafeArea(child: _report != null ? _review(_report!) : (running ? _progress() : _choose())),
      ),
    );
  }

  Widget _choose() {
    final l = context.l;
    final files = widget.folder.files;
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: files.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return CheckboxListTile(
                  title: Text(l.filesFound(files.length)),
                  subtitle: Text(l.folderHint),
                  tristate: true,
                  value: _chosen.isEmpty ? false : (_chosen.length == files.length ? true : null),
                  onChanged: (_) => setState(() => _chosen.length == files.length ? _chosen.clear() : _chosen.addAll(files)),
                );
              }
              final f = files[i - 1];
              return CheckboxListTile(
                title: Text(f.name),
                subtitle: f.folders.isEmpty ? null : Text(f.folders.join(' / ')),
                value: _chosen.contains(f),
                onChanged: (v) => setState(() => v! ? _chosen.add(f) : _chosen.remove(f)),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _chosen.isEmpty ? null : _start, child: Text(l.importCount(_chosen.length))),
          ),
        ),
      ],
    );
  }

  Widget _progress() {
    final l = context.l;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          spacing: 20,
          children: [
            Semantics(liveRegion: true, child: Text(l.importingOf(_done + 1, _total), style: context.type.titleLarge)),
            LinearProgressIndicator(value: _total == 0 ? 0 : _done / _total, minHeight: 6),
            Text(_current, textAlign: TextAlign.center),
            OutlinedButton(
              onPressed: _stopping
                  ? null
                  : () {
                      _importer!.cancel();
                      setState(() => _stopping = true);
                    },
              child: Text(_stopping ? l.stoppingImport : l.stop),
            ),
          ],
        ),
      ),
    );
  }

  Widget _review(FolderImportReport r) {
    final l = context.l;
    final all = {for (final b in ref.watch(booksProvider).value ?? const <Book>[]) b.id: b};
    final categories = {for (final c in ref.watch(categoriesProvider).value ?? const <Category>[]) c.id: c.name};
    final prefs = ref.watch(prefsProvider);
    final books = [for (final id in r.imported) ?all[id]];
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                sliver: SliverList.list(
                  children: [
                    Text(l.importedCount(r.imported.length), style: context.type.titleLarge),
                    if (r.duplicates > 0) Text(l.duplicatesCount(r.duplicates)),
                    if (r.failed.isNotEmpty)
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        leading: const Icon(Icons.error_outline),
                        title: Text(l.failedCount(r.failed.length)),
                        children: [
                          for (final (name, e) in r.failed)
                            ListTile(contentPadding: EdgeInsets.zero, title: Text(name), subtitle: Text(importErrorText(context, e))),
                        ],
                      ),
                    if (books.isNotEmpty) Text(l.reviewHint, style: context.type.bodySmall),
                  ],
                ),
              ),
              SliverList.builder(
                itemCount: books.length,
                itemBuilder: (context, i) {
                  final b = books[i];
                  return Consumer(
                    builder: (context, ref, _) {
                      final s = ref.watch(strategyProvider(b.id)).value;
                      final used = prefs.strategyMinutes(b.id) != null;
                      return ListTile(
                        title: Text(b.title),
                        subtitle: Text([categories[b.categoryId] ?? l.noCategory, if (s != null) strategySummary(context, s)].join('\n')),
                        isThreeLine: s != null,
                        leading: Icon(
                          used ? Icons.check_circle : Icons.menu_book_outlined,
                          color: context.colors.primary,
                          semanticLabel: used ? l.strategyInUse : null,
                        ),
                        trailing: IconButton(
                          tooltip: l.editDetails,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => editBook(context, ref, b),
                        ),
                        onTap: () => showStrategy(context, b.id),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton(onPressed: () => Navigator.pop(context), child: Text(l.done)),
              if (books.isNotEmpty) OutlinedButton(onPressed: () => _useAll(r.imported), child: Text(l.useAllStrategies)),
            ],
          ),
        ),
      ],
    );
  }
}
