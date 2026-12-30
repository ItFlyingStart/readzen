import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/settings/prefs.dart';
import '../../core/text/blocks.dart';
import '../../core/theme/app_theme.dart';
import 'book_cover.dart';
import 'categories.dart';
import 'category_manager.dart';
import 'folder_import_screen.dart';
import 'strategy_sheet.dart';

String importErrorText(BuildContext context, ImportError e) => switch (e) {
  ImportError.unsupported => context.l.errUnsupported,
  ImportError.malformed => context.l.errMalformed,
  ImportError.drm => context.l.errDrm,
  ImportError.tooLarge => context.l.errTooLarge,
  ImportError.unsafe => context.l.errUnsafe,
  ImportError.empty => context.l.errEmpty,
  ImportError.storage => context.l.errStorage,
};

/// Shows a blocking progress dialog while [work] runs.
Future<T> withProgress<T>(BuildContext context, String message, Future<T> Function() work) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 20),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  try {
    return await work();
  } finally {
    navigator.pop();
  }
}

Future<void> showProblem(BuildContext context, String title, String body) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title),
    content: SingleChildScrollView(child: Text(body)),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.close))],
  ),
);

/// Asks whether to import one book or a whole folder.
Future<void> importMenu(BuildContext context, WidgetRef ref) async {
  final l = context.l;
  final folder = await showAppSheet<bool>(
    context,
    title: l.importTitle,
    children: [
      Builder(
        builder: (context) => Column(
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: Text(l.importOne),
              subtitle: Text(l.importOneHint),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.folder_open_outlined),
              title: Text(l.importFolder),
              subtitle: Text(l.importFolderHint),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ],
  );
  if (folder == null || !context.mounted) return;
  await (folder ? importFolder(context, ref) : importBook(context, ref));
}

Future<void> importBook(BuildContext context, WidgetRef ref) async {
  final file = await FilePicker.pickFile();
  if (file == null || !context.mounted) return;
  try {
    final r = await withProgress(
      context,
      context.l.importing,
      () => ref.read(bookRepositoryProvider).import(file.name, file.readAsByteStream()),
    );
    if (!context.mounted) return;
    if (r.duplicate) return toast(context, r.repaired ? context.l.bookRepaired : context.l.alreadyInLibrary);
    final db = ref.read(dbProvider);
    final category = suggestCategory(title: r.title, author: r.author, subjects: r.subjects, genreName: (g) => genreLabel(context, g));
    if (category != null) await db.assignCategory(r.bookId, category);
    if (!context.mounted) return;
    toast(context, category == null ? context.l.bookAdded : context.l.bookAddedTo(category));
    unawaited(context.push('/book/${r.bookId}'));
  } catch (e) {
    if (!context.mounted) return;
    await showProblem(context, context.l.importFailed, importErrorText(context, e is ImportException ? e.error : ImportError.storage));
  }
}

Future<void> editBook(BuildContext context, WidgetRef ref, Book book) =>
    showAppSheet<void>(context, title: context.l.bookDetails, children: [_BookForm(book)]);

class _BookForm extends ConsumerStatefulWidget {
  const _BookForm(this.book);
  final Book book;
  @override
  ConsumerState<_BookForm> createState() => _BookFormState();
}

class _BookFormState extends ConsumerState<_BookForm> {
  late final _title = TextEditingController(text: widget.book.title);
  late final _author = TextEditingController(text: widget.book.author);
  final _category = TextEditingController();
  late int? _categoryId = widget.book.categoryId;
  late final bool _listed = const {'en', 'nl'}.contains(widget.book.language);
  late String _language = _listed ? widget.book.language : '';

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _category.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final db = ref.read(dbProvider);
    var category = _categoryId;
    final name = _category.text.trim();
    if (name.isNotEmpty) {
      category = await db.categoryNamed(name);
    }
    final title = _title.text.trim();
    await (db.update(db.books)..where((b) => b.id.equals(widget.book.id))).write(
      BooksCompanion(
        title: title.isEmpty ? const Value.absent() : Value(title),
        author: Value(_author.text.trim()),
        categoryId: Value(category),
        // Keep a language from the file that the menu does not list.
        language: _language.isEmpty && !_listed ? const Value.absent() : Value(_language),
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        TextField(
          controller: _title,
          decoration: InputDecoration(labelText: l.title),
        ),
        TextField(
          controller: _author,
          decoration: InputDecoration(labelText: l.author),
        ),
        DropdownButtonFormField<String>(
          initialValue: _language,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.bookLanguage),
          items: [
            DropdownMenuItem(value: '', child: Text(l.otherLanguage)),
            DropdownMenuItem(value: 'en', child: Text(l.english)),
            DropdownMenuItem(value: 'nl', child: Text(l.dutch)),
          ],
          onChanged: (v) => _language = v!,
        ),
        DropdownButtonFormField<int?>(
          key: ValueKey(categories.length),
          initialValue: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.category),
          items: [
            DropdownMenuItem(child: Text(l.noCategory)),
            for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
          ],
          onChanged: (v) => _categoryId = v,
        ),
        TextField(
          controller: _category,
          decoration: InputDecoration(labelText: l.newCategory),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}

/// Sorts in place. Books already come in recently read order.
void sortBooks(List<Book> books, LibrarySort by) {
  int text(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());
  switch (by) {
    case LibrarySort.recent:
      break;
    case LibrarySort.title:
      books.sort((a, b) => text(a.title, b.title));
    case LibrarySort.author:
      books.sort((a, b) => a.author == b.author ? text(a.title, b.title) : text(a.author, b.author));
    case LibrarySort.progress:
      books.sort((a, b) => b.progress.compareTo(a.progress));
  }
}

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _query = '';
  int? _category;

  Future<void> _menu(Book book) => showAppSheet<void>(
    context,
    title: book.title,
    children: [
      ListTile(
        leading: const Icon(Icons.edit_outlined),
        title: Text(context.l.editDetails),
        onTap: () {
          Navigator.of(context, rootNavigator: false).pop();
          editBook(context, ref, book);
        },
      ),
      ListTile(
        leading: const Icon(Icons.route_outlined),
        title: Text(context.l.strategy),
        onTap: () {
          Navigator.of(context, rootNavigator: false).pop();
          showStrategy(context, book.id);
        },
      ),
      ListTile(
        leading: const Icon(Icons.delete_outline),
        title: Text(context.l.deleteBook),
        onTap: () async {
          Navigator.of(context, rootNavigator: false).pop();
          final yes = await confirm(
            context,
            title: context.l.deleteBookTitle(book.title),
            body: context.l.deleteBookBody,
            action: context.l.delete,
          );
          if (yes) await ref.read(bookRepositoryProvider).delete(book);
        },
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final books = ref.watch(booksProvider).value;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final used = {for (final b in books ?? const <Book>[]) b.categoryId};
    final q = _query.toLowerCase();
    final category = used.contains(_category) ? _category : null;
    final shown = [
      for (final b in books ?? const <Book>[])
        if ((category == null || b.categoryId == category) && (b.title.toLowerCase().contains(q) || b.author.toLowerCase().contains(q))) b,
    ];
    sortBooks(shown, prefs.librarySort);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.5);
    return Scaffold(
      appBar: mainAppBar(
        context,
        l.library,
        actions: [
          if (shown.isNotEmpty) ...[
            PopupMenuButton<LibrarySort>(
              tooltip: l.sortBy,
              icon: const Icon(Icons.sort),
              initialValue: prefs.librarySort,
              onSelected: (v) => ref.read(prefsProvider.notifier).put('librarySort', v.name),
              itemBuilder: (_) => [
                for (final v in LibrarySort.values)
                  CheckedPopupMenuItem(
                    value: v,
                    checked: v == prefs.librarySort,
                    child: Text(switch (v) {
                      LibrarySort.recent => l.sortRecent,
                      LibrarySort.title => l.sortTitle,
                      LibrarySort.author => l.sortAuthor,
                      LibrarySort.progress => l.sortProgress,
                    }),
                  ),
              ],
            ),
            IconButton(
              tooltip: prefs.libraryList ? l.showGrid : l.showList,
              icon: Icon(prefs.libraryList ? Icons.grid_view : Icons.view_list_outlined),
              onPressed: () => ref.read(prefsProvider.notifier).put('libraryList', !prefs.libraryList),
            ),
          ],
          IconButton(tooltip: l.categories, icon: const Icon(Icons.label_outline), onPressed: () => manageCategories(context)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => importMenu(context, ref),
        icon: const Icon(Icons.add),
        label: Text(l.importTitle),
      ),
      body: books == null
          ? const Center(child: CircularProgressIndicator())
          : books.isEmpty
          ? const _EmptyLibrary()
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: l.searchLibrary,
                        prefixIcon: const Icon(Icons.search),
                        contentPadding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ),
                if (categories.any((c) => used.contains(c.id)))
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Row(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text(l.allBooks),
                            selected: category == null,
                            onSelected: (_) => setState(() => _category = null),
                          ),
                          for (final c in categories.where((c) => used.contains(c.id)))
                            ChoiceChip(
                              label: Text(c.name),
                              selected: category == c.id,
                              onSelected: (_) => setState(() => _category = c.id),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (shown.isEmpty)
                  SliverFillRemaining(hasScrollBody: false, child: Center(child: Text(l.noResults)))
                else if (prefs.libraryList)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
                    sliver: SliverList.builder(itemCount: shown.length, itemBuilder: (context, i) => _row(shown[i])),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                    sliver: SliverGrid.builder(
                      gridDelegate: _CoverGrid(maxWidth: 170 * scale, textHeight: 84 * scale),
                      itemCount: shown.length,
                      itemBuilder: (context, i) => _tile(shown[i]),
                    ),
                  ),
              ],
            ),
    );
  }

  String _status(Book b) => b.progress >= 0.99
      ? context.l.statusFinished
      : (b.openedAt == null ? context.l.statusNew : context.l.percentRead((b.progress * 100).round()));

  Widget _row(Book book) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 4),
    leading: SizedBox(width: 40, child: BookCover(book)),
    title: Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis),
    subtitle: Text([if (book.author.isNotEmpty) book.author, _status(book)].join(' · ')),
    trailing: IconButton(tooltip: context.l.bookOptions, icon: const Icon(Icons.more_vert), onPressed: () => _menu(book)),
    onTap: () => context.push('/book/${book.id}'),
    onLongPress: () => _menu(book),
  );

  Widget _tile(Book book) => Semantics(
    button: true,
    label: context.l.bookSemantics(book.title, book.author, (book.progress * 100).round()),
    onLongPressHint: context.l.bookOptions,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push('/book/${book.id}'),
      onLongPress: () => _menu(book),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookCover(book),
            const SizedBox(height: 8),
            Flexible(
              child: Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.type.titleSmall),
            ),
            const SizedBox(height: 2),
            Text(_status(book), maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.bodySmall),
          ],
        ),
      ),
    ),
  );
}

/// Grid whose cells fit a 2:3 cover plus a title that grows with text size.
class _CoverGrid extends SliverGridDelegate {
  const _CoverGrid({required this.maxWidth, required this.textHeight});
  final double maxWidth;
  final double textHeight;
  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final width = constraints.crossAxisExtent;
    final count = (width / maxWidth).ceil().clamp(2, 12);
    final cell = (width - (count - 1) * 16) / count;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: count,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      mainAxisExtent: cell * 1.5 + textHeight,
    ).getLayout(constraints);
  }

  @override
  bool shouldRelayout(_CoverGrid old) => old.maxWidth != maxWidth || old.textHeight != textHeight;
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary();
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 32, 32, 100),
      child: Column(
        spacing: 12,
        children: [
          Icon(Icons.auto_stories_outlined, size: 88, color: context.colors.primary),
          Text(context.l.emptyLibrary, style: context.type.titleLarge, textAlign: TextAlign.center),
          Text(context.l.emptyLibraryHint, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}
