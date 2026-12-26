import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import 'categories.dart';

Future<void> manageCategories(BuildContext context) =>
    showAppSheet<void>(context, title: context.l.categories, children: const [_CategoryManager()]);

class _CategoryManager extends ConsumerWidget {
  const _CategoryManager();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final db = ref.watch(dbProvider);
    final books = ref.watch(booksProvider).value ?? const <Book>[];
    final all = ref.watch(categoriesProvider).value ?? const <Category>[];
    if (all.isEmpty) return Text(l.noCategories);
    return Column(
      children: [
        for (final c in all)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(c.name),
            subtitle: Text(l.booksCount(books.where((b) => b.categoryId == c.id).length)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l.renameCategory,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    final name = await showDialog<String>(context: context, builder: (_) => _NameDialog(c.name));
                    if (name != null && name.trim().isNotEmpty) await db.renameCategory(c, name);
                  },
                ),
                IconButton(
                  tooltip: l.deleteCategory,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    if (await confirm(context, title: '${l.deleteCategory}: ${c.name}', body: l.deleteCategoryBody, action: l.delete)) {
                      await db.deleteCategory(c);
                    }
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog(this.name);
  final String name;
  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _text = TextEditingController(text: widget.name);
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(context.l.renameCategory),
    content: TextField(controller: _text, autofocus: true, decoration: InputDecoration(helperText: context.l.renameCategoryHint, helperMaxLines: 4)),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l.cancel)),
      FilledButton(onPressed: () => Navigator.pop(context, _text.text), child: Text(context.l.save)),
    ],
  );
}
