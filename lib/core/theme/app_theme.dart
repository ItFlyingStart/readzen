import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

abstract final class Tokens {
  static const background = Color(0xFF101B2B);
  static const surface = Color(0xFF1B2B3F);
  static const elevated = Color(0xFF263B51);
  static const accent = Color(0xFF52D6BE);
  static const warm = Color(0xFFF5C77B);
  static const text = Color(0xFFF3F4F1);
  static const muted = Color(0xFFA9B9C9);
  static const paper = Color(0xFFF5F0E5);
  static const ink = Color(0xFF233247);
}

/// Colours for the reading page, independent of the app theme.
class ReaderPalette {
  const ReaderPalette(this.background, this.text, this.highlight, this.marker, this.link);
  final Color background;
  final Color text;
  final Color highlight;
  final Color marker;
  final Color link;
  Brightness get brightness => ThemeData.estimateBrightnessForColor(background);

  static const all = {
    'midnight': ReaderPalette(Tokens.background, Tokens.text, Color(0xFF28554F), Tokens.accent, Tokens.accent),
    'paper': ReaderPalette(Tokens.paper, Tokens.ink, Color(0xFFCDE5DC), Color(0xFF14695C), Color(0xFF14695C)),
    'bright': ReaderPalette(Colors.white, Color(0xFF101418), Color(0xFFFFE9B8), Color(0xFF8A5A00), Color(0xFF0B5FA5)),
    'warm': ReaderPalette(Color(0xFF2A2017), Color(0xFFF7E6CC), Color(0xFF5A4224), Tokens.warm, Tokens.warm),
    'contrast': ReaderPalette(Colors.black, Colors.white, Color(0xFF004A40), Color(0xFFFFE54A), Color(0xFFFFE54A)),
  };
  static ReaderPalette of(String name) => all[name] ?? all['midnight']!;
}

ThemeData appTheme(Brightness brightness) {
  final scheme = brightness == Brightness.dark
      ? const ColorScheme.dark(
          primary: Tokens.accent,
          onPrimary: Tokens.background,
          secondary: Tokens.warm,
          onSecondary: Tokens.background,
          surface: Tokens.background,
          onSurface: Tokens.text,
          onSurfaceVariant: Tokens.muted,
          surfaceContainerLowest: Tokens.background,
          surfaceContainerLow: Tokens.surface,
          surfaceContainer: Tokens.surface,
          surfaceContainerHigh: Tokens.elevated,
          surfaceContainerHighest: Tokens.elevated,
          secondaryContainer: Color(0xFF28554F),
          onSecondaryContainer: Tokens.text,
          outline: Tokens.muted,
          outlineVariant: Color(0xFF35465A),
        )
      : const ColorScheme.light(
          primary: Color(0xFF14695C),
          onPrimary: Colors.white,
          secondary: Color(0xFF8A5A00),
          onSecondary: Colors.white,
          surface: Tokens.paper,
          onSurface: Tokens.ink,
          onSurfaceVariant: Color(0xFF4B5B6E),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Color(0xFFFDFAF3),
          surfaceContainer: Color(0xFFFDFAF3),
          surfaceContainerHigh: Color(0xFFEAE3D4),
          surfaceContainerHighest: Color(0xFFEAE3D4),
          secondaryContainer: Color(0xFFCDE5DC),
          onSecondaryContainer: Tokens.ink,
          outline: Color(0xFF5C6B7C),
          outlineVariant: Color(0xFFD3CAB8),
        );
  const tap = Size(48, 48);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(backgroundColor: scheme.surface, foregroundColor: scheme.onSurface, elevation: 0),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainer,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: scheme.surfaceContainer, showDragHandle: true),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: tap)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: tap)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: tap)),
  );
}

extension L10n on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get type => Theme.of(this).textTheme;
  bool get reducedMotion => MediaQuery.disableAnimationsOf(this);
}

/// Scrollable bottom sheet that stays usable with very large text.
Future<T?> showAppSheet<T>(BuildContext context, {required String title, required List<Widget> children}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(header: true, child: Text(title, style: context.type.titleLarge)),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );

Future<bool> confirm(BuildContext context, {required String title, required String body, required String action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

void toast(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));
