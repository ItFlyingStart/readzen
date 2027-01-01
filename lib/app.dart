import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/course/course_screen.dart';
import 'features/course/exercise_screen.dart';
import 'features/home/home_screen.dart';
import 'features/library/library_screen.dart';
import 'features/progress/progress_screen.dart';
import 'features/reader/reader_screen.dart';
import 'features/settings/privacy_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/speak/speak_screen.dart';
import 'features/zen/break_screen.dart';
import 'features/zen/retreat_screen.dart';
import 'features/zen/zen_screen.dart';
import 'l10n/app_localizations.dart';

final routerProvider = Provider((ref) {
  final root = GlobalKey<NavigatorState>();
  GoRoute full(String path, Widget Function(GoRouterState) build) =>
      GoRoute(path: path, parentNavigatorKey: root, builder: (_, s) => build(s));
  StatefulShellBranch tab(String path, Widget child) => StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (_, _) => child)],
  );
  final router = GoRouter(
    navigatorKey: root,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => _Shell(shell),
        branches: [
          tab('/', const HomeScreen()),
          tab('/library', const LibraryScreen()),
          tab('/zen', const ZenScreen()),
          tab('/progress', const ProgressScreen()),
        ],
      ),
      full('/settings', (_) => const SettingsScreen()),
      full('/privacy', (_) => const PrivacyScreen()),
      full('/course', (_) => const CourseScreen()),
      full('/course/lesson/:id', (s) => LessonScreen(key: s.pageKey, id: s.pathParameters['id']!)),
      full('/course/exercise', (s) => ExerciseScreen(lesson: s.uri.queryParameters['lesson'])),
      full('/book/:id', (s) => ReaderScreen(bookId: int.parse(s.pathParameters['id']!), practise: s.uri.queryParameters['speak'] == '1')),
      full('/break/:type', (s) => BreakScreen(type: BreakType.values.byName(s.pathParameters['type']!))),
      full('/retreat/:id', (s) => RetreatScreen(id: s.pathParameters['id']!)),
      full('/speak/:book/:chapter/:start/:end', (s) {
        int n(String k) => int.parse(s.pathParameters[k]!);
        return SpeakScreen(bookId: n('book'), chapter: n('chapter'), start: n('start'), end: n('end'));
      }),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class ReadZenApp extends ConsumerWidget {
  const ReadZenApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(prefsProvider);
    return MaterialApp.router(
      title: 'ReadZen',
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: prefs.themeMode,
      locale: prefs.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      routerConfig: ref.watch(routerProvider),
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell(this.shell);
  final StatefulNavigationShell shell;
  @override
  Widget build(BuildContext context) {
    NavigationDestination item(IconData icon, IconData selected, String label) =>
        NavigationDestination(icon: Icon(icon), selectedIcon: Icon(selected), label: label);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          item(Icons.home_outlined, Icons.home, context.l.home),
          item(Icons.menu_book_outlined, Icons.menu_book, context.l.library),
          item(Icons.spa_outlined, Icons.spa, context.l.zen),
          item(Icons.insights_outlined, Icons.insights, context.l.progress),
        ],
      ),
    );
  }
}
