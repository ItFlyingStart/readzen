import 'dart:async';
import 'dart:isolate';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:material_ui/material_ui.dart';

import '../../core/database/database.dart';
import '../../core/text/segmentation.dart';
import '../../core/theme/app_theme.dart';

typedef SearchText = ({int chapter, String? title, String text});

/// One place where the searched words occur, with some text around it.
class SearchHit {
  const SearchHit(this.chapter, this.title, this.range, this.before, this.match, this.after);
  final int chapter;
  final String? title;
  final TextSpanRange range;
  final String before;
  final String match;
  final String after;
}

const _alike = {
  "'": "['‘’ʼ]", '"': '["“”„«»]', '-': '[-‐‑–—]', 'a': '[aàáâãäå]', 'c': '[cç]', 'e': '[eèéêë]', 'i': '[iìíîï]', 'n': '[nñ]', //
  'o': '[oòóôõö]', 'u': '[uùúûü]', 'y': '[yýÿ]',
};

/// Finds [query] in the book, whatever its capitals, accents or kind of quotes.
List<SearchHit> searchBook(List<SearchText> chapters, String query, {int limit = 200}) {
  final words = query.trim().toLowerCase();
  if (words.length < 2) return const [];
  final pattern = RegExp(
    [for (final c in words.split('')) c.trim().isEmpty ? r'\s' : _alike[c] ?? RegExp.escape(c)]
        .join()
        .replaceAll(RegExp(r'(\\s)+'), r'\s+'),
    caseSensitive: false,
    unicode: true,
  );
  final hits = <SearchHit>[];
  for (final c in chapters) {
    for (final m in pattern.allMatches(c.text)) {
      var from = m.start - 40, to = m.end + 60;
      from = from <= 0 ? 0 : c.text.indexOf(RegExp(r'\s'), from) + 1;
      if (from > m.start) from = m.start;
      to = to >= c.text.length ? c.text.length : c.text.lastIndexOf(RegExp(r'\s'), to);
      if (to < m.end) to = m.end;
      String flat(int a, int b) => c.text.substring(a, b).replaceAll(RegExp(r'\s+'), ' ');
      hits.add(
        SearchHit(
          c.chapter,
          c.title,
          TextSpanRange(m.start, m.end),
          '${from > 0 ? '…' : ''}${flat(from, m.start)}',
          flat(m.start, m.end),
          '${flat(m.end, to)}${to < c.text.length ? '…' : ''}',
        ),
      );
      if (hits.length == limit) return hits;
    }
  }
  return hits;
}

/// Runs away from the screen, so typing stays smooth in long books.
Future<List<SearchHit>> _search(List<SearchText> chapters, String query) => Isolate.run(() => searchBook(chapters, query));

/// Full-screen search. Pops with the chosen [SearchHit].
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.db, required this.bookId, this.initial = ''});
  final AppDatabase db;
  final int bookId;
  final String initial;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final _text = TextEditingController(text: widget.initial);
  late final Future<List<SearchText>> _chapters = _load();
  Timer? _wait;
  List<SearchHit>? _hits;

  @override
  void initState() {
    super.initState();
    if (widget.initial.isNotEmpty) _run();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<List<SearchText>> _load() async {
    String? title; // pages without a name belong to the chapter before
    return [
      for (final c
          in await (widget.db.select(widget.db.chapters)
                ..where((c) => c.bookId.equals(widget.bookId))
                ..orderBy([(c) => OrderingTerm(expression: c.ordinal)]))
              .get())
        (chapter: c.ordinal, title: title = c.title ?? title, text: c.content),
    ];
  }

  Future<void> _run() async {
    final query = _text.text;
    if (query.trim().length < 2) return setState(() => _hits = null);
    final hits = await _search(await _chapters, query);
    if (mounted && query == _text.text) setState(() => _hits = hits);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final hits = _hits;
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _text,
          autofocus: widget.initial.isEmpty,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l.searchBook,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
          onChanged: (_) {
            _wait?.cancel();
            _wait = Timer(const Duration(milliseconds: 250), _run);
          },
        ),
        actions: [
          IconButton(
            tooltip: l.clear,
            icon: const Icon(Icons.close),
            onPressed: () {
              _text.clear();
              _run();
            },
          ),
        ],
      ),
      body: hits == null
          ? const SizedBox.shrink()
          : ListView.builder(
              itemCount: hits.length + 1,
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(hits.length == 200 ? l.searchMany(200) : l.searchCount(hits.length), style: context.type.bodySmall),
                    ),
                  );
                }
                final h = hits[i - 1];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                  title: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: h.before),
                        TextSpan(
                          text: h.match,
                          style: TextStyle(fontWeight: FontWeight.w700, color: context.colors.primary),
                        ),
                        TextSpan(text: h.after),
                      ],
                    ),
                    style: context.type.bodyMedium,
                  ),
                  subtitle: Text(h.title ?? l.chapterN(h.chapter + 1), style: context.type.bodySmall),
                  onTap: () => Navigator.pop(context, h),
                );
              },
            ),
    );
  }
}
