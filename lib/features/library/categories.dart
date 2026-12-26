import 'package:drift/drift.dart';

import '../../core/database/database.dart';

enum Genre {
  scienceFiction, fantasy, mystery, romance, children, poetry, fiction, //
  biography, history, philosophy, religion, health, selfHelp, business, technology, science, cooking, travel, languages, art;

  bool get isStory => index <= fiction.index;

  /// Subjects that are usually read to learn something.
  bool get isStudy => const {history, philosophy, health, selfHelp, business, technology, science, languages}.contains(this);
}

RegExp _r(String words) => RegExp('(?<![\\p{L}])(?:$words)(?![\\p{L}])', caseSensitive: false, unicode: true);

/// English and Dutch words, most specific genre first.
final _words = {
  Genre.scienceFiction: _r(r'science[ -]?fiction|sci-?fi|sf|sciencefiction|dystopi\w*'),
  Genre.fantasy: _r(r'fantasy|fairy tales?|sprookjes?|magic|mytholog\w+'),
  Genre.mystery: _r(r'myster(?:y|ies)|detectives?|crime|thrillers?|misdaad|suspense|spanning|horror'),
  Genre.romance: _r(r'romance|love stories|romantiek|liefdesromans?'),
  Genre.children: _r(r'juvenile\w*|child(?:ren)?(?:[’' "'" r']s)?|young adult|kinder\w*|jeugd\w*'),
  Genre.poetry: _r(r'poetry|poems?|gedichten|po[eë]zie'),
  Genre.fiction: _r(r'fiction|fictie|novels?|romans?|literature|literatuur|stories|verhalen|drama|plays|classics?|klassiekers?'),
  Genre.biography: _r(r'(?:auto)?biograph\w+|(?:auto)?biografi\w+|memoirs?|diaries|dagboek\w*'),
  Genre.history: _r(r'history|histories|geschiedenis|historical|historisch'),
  Genre.philosophy: _r(r'philosoph\w+|filosofi\w+|ethics|ethiek|logic|logica'),
  Genre.religion: _r(r'relig\w+|bible|bijbel|theolog\w+|christian\w*|islam\w*|buddhis\w+|boeddhis\w+|spiritualit\w+'),
  Genre.health: _r(r'health|gezondheid|medic\w+|fitness|nutrition|voeding'),
  Genre.selfHelp: _r(r'self[ -]?help|zelfhulp|personal (?:growth|development)|persoonlijke ontwikkeling|mindfulness'),
  Genre.business: _r(r'business|economics?|economie|finance|financi\w+|management|marketing|ondernemen'),
  Genre.technology: _r(r'computers?|programming|programmeren|software|technology|technologie|engineering|techniek'),
  Genre.science: _r(r'scien(?:ce|ces|tific)|wetenschap\w*|physics|natuurkunde|biolog\w+|chemistry|scheikunde|mathematics|wiskunde|astronom\w+|psycholog(?:y|ie)|nature|natuur'),
  Genre.cooking: _r(r'cook(?:ing|ery|books?)|koken|kookboek\w*|recipes?|recepten'),
  Genre.travel: _r(r'travel\w*|reizen|reisgids\w*|voyages'),
  Genre.languages: _r(r'languages? (?:learning|study)|foreign language\w*|grammar|grammatica|vocabulary|taalcursus\w*'),
  Genre.art: _r(r'arts?|kunst|music|muziek|photography|fotografie|architectu\w+|design'),
};

/// Finds the genre in subject headings or a category name; null when unclear.
Genre? genreOf(String text) {
  // "Whaling -- History -- Fiction" is a story, not a history book.
  final plain = text.replaceAll(RegExp(r'non-?\s?fiction|non-?fictie', caseSensitive: false), ' ');
  final hits = [for (final e in _words.entries) if (e.value.hasMatch(plain)) e.key];
  return hits.where((g) => g.isStory).firstOrNull ?? hits.firstOrNull;
}

/// Titles mislead ("The Secret History"), so only clear kinds are used.
Genre? genreOfTitle(String title) {
  final g = genreOf(title);
  return const {Genre.cooking, Genre.technology, Genre.languages, Genre.poetry, Genre.biography}.contains(g) ? g : null;
}

const _genericFolders = {
  'download', 'downloads', 'documents', 'documenten', 'books', 'book', 'boeken', 'ebooks', 'ebook', 'e-books', 'epub', 'epubs', 'kindle', 'mobi', 'azw3', 'fb2', //
  'txt', 'text', 'library', 'bibliotheek', 'calibre', 'calibre library', 'new folder', 'nieuwe map', 'files', 'bestanden', 'readzen',
};

/// Chooses a category name: the user's own subfolders first, then the genre in
/// the book, then the picked folder. Returns null when none of these help.
String? suggestCategory({
  required String title,
  required String author,
  List<String> subjects = const [],
  List<String> folders = const [],
  String root = '',
  required String Function(Genre) genreName,
}) {
  Set<String> parts(String s) => {for (final m in RegExp(r'[\p{L}\p{N}]+', unicode: true).allMatches(s.toLowerCase())) m[0]!};
  final authorParts = parts(author), titleParts = parts(title);
  // Libraries are often sorted by author and title, which are not categories.
  bool usable(String folder) {
    final f = parts(folder);
    if (f.isEmpty || folder.length > 40 || _genericFolders.contains(folder.trim().toLowerCase())) return false;
    if (f.every((x) => RegExp(r'^\d+$').hasMatch(x))) return false;
    if (authorParts.isNotEmpty && (f.containsAll(authorParts) || authorParts.containsAll(f))) return false;
    return titleParts.isEmpty || !(f.containsAll(titleParts) || titleParts.containsAll(f));
  }

  String clean(String s) => s.replaceAll('_', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  final own = folders.where(usable).firstOrNull;
  if (own != null) return clean(own);
  final genre = genreOf(subjects.join('; ')) ?? genreOfTitle(title);
  if (genre != null) return genreName(genre);
  return usable(root) ? clean(root) : null;
}

extension CategoryStore on AppDatabase {
  /// The category called [name], ignoring capitals. Created when missing.
  Future<int> categoryNamed(String name) => transaction(() async {
    final wanted = name.trim();
    final all = await select(categories).get();
    final found = all.where((c) => c.name.toLowerCase() == wanted.toLowerCase()).firstOrNull;
    return found?.id ?? await into(categories).insert(CategoriesCompanion.insert(name: wanted));
  });

  Future<void> assignCategory(int bookId, String name) async {
    final id = await categoryNamed(name);
    await (update(books)..where((b) => b.id.equals(bookId))).write(BooksCompanion(categoryId: Value(id)));
  }

  /// Renames a category. If [name] already exists, its books move there.
  Future<void> renameCategory(Category c, String name) => transaction(() async {
    final all = await select(categories).get();
    final other = all.where((x) => x.id != c.id && x.name.toLowerCase() == name.trim().toLowerCase()).firstOrNull;
    if (other == null) {
      await (update(categories)..where((x) => x.id.equals(c.id))).write(CategoriesCompanion(name: Value(name.trim())));
    } else {
      await (update(books)..where((b) => b.categoryId.equals(c.id))).write(BooksCompanion(categoryId: Value(other.id)));
      await deleteCategory(c);
    }
  });

  /// Removes the category; its books stay, without a category.
  Future<void> deleteCategory(Category c) => (delete(categories)..where((x) => x.id.equals(c.id))).go();
}
