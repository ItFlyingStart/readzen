import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';

const _covers = [
  [Color(0xFF28665F), Color(0xFF173F3B)],
  [Color(0xFF385776), Color(0xFF22384F)],
  [Color(0xFF806547), Color(0xFF52402D)],
  [Color(0xFF5B4A72), Color(0xFF3A2F4B)],
  [Color(0xFF315C54), Color(0xFF1F3C37)],
];

/// The book's own cover, or one drawn from its title.
class BookCover extends ConsumerWidget {
  const BookCover(this.book, {super.key});
  final Book book;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: book.hasCover
            ? Image.file(
                ref.watch(bookRepositoryProvider).coverFile(book),
                fit: BoxFit.cover,
                cacheWidth: 400,
                errorBuilder: (_, _, _) => _fallback(),
              )
            : _fallback(),
      ),
    ),
  );

  Widget _fallback() => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: _covers[book.contentHash.codeUnits.fold(0, (a, b) => a + b) % _covers.length],
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(10),
      // Decorative: the title is repeated as real text next to every cover.
      child: MediaQuery.withNoTextScaling(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                book.title,
                overflow: TextOverflow.fade,
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600, fontFamily: Fonts.book),
              ),
            ),
            Container(height: 2, width: 28, color: Tokens.primary),
            const SizedBox(height: 6),
            Text(
              book.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ],
        ),
      ),
    ),
  );
}
