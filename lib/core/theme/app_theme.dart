import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

abstract final class Tokens {
  static const background = Color(0xFF101A23);
  static const surface = Color(0xFF192733);
  static const raised = Color(0xFF223441);
  static const primary = Color(0xFF75D5BF);
  static const onPrimary = Color(0xFF10251F);
  static const text = Color(0xFFF3F4EF);
  static const secondary = Color(0xFFB5C4C8);
  static const outline = Color(0xFF3C505B);
  static const accent = Color(0xFFE4C28A);
  static const selected = Color(0xFF24483F);

  static const lightBackground = Color(0xFFF6F4EF);
  static const lightSurface = Colors.white;
  static const lightRaised = Color(0xFFE9EDE9);
  static const lightPrimary = Color(0xFF176B5B);
  static const lightText = Color(0xFF172823);
  static const lightSecondary = Color(0xFF465D57);
  static const lightOutline = Color(0xFFCBD4CF);
  static const lightAccent = Color(0xFF795722);
  static const lightSelected = Color(0xFFCCE4D8);
}

/// Bundled typefaces. Missing glyphs come from the phone's own fonts.
abstract final class Fonts {
  static const ui = 'Inter';
  static const book = 'Lora';
}

abstract final class Radii {
  static const card = 18.0;
  static const control = 14.0;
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

  /// Behind marked text.
  Color get note => brightness == Brightness.dark ? const Color(0xFF5C4A1E) : const Color(0xFFFFDF7A);

  /// The strongest dimming that keeps text and links readable on this page.
  double get dimLimit {
    for (var i = 80; i > 0; i--) {
      if (contrast(dimmed(text, i / 100), background) >= 4.5 && contrast(dimmed(link, i / 100), background) >= 3) return i / 100;
    }
    return 0;
  }

  Color dimmed(Color color, double by) => Color.lerp(color, background, by)!;

  static const all = {
    'midnight': ReaderPalette(Tokens.background, Tokens.text, Color(0xFF23433F), Tokens.primary, Tokens.primary),
    'paper': ReaderPalette(Tokens.lightBackground, Tokens.lightText, Color(0xFFE2D3AF), Tokens.lightPrimary, Tokens.lightPrimary),
    'bright': ReaderPalette(Colors.white, Color(0xFF101418), Color(0xFFFFE9B8), Color(0xFF8A5A00), Color(0xFF0B5FA5)),
    'warm': ReaderPalette(Color(0xFF2A2017), Color(0xFFF7E6CC), Color(0xFF5A4224), Tokens.accent, Tokens.accent),
    'contrast': ReaderPalette(Colors.black, Colors.white, Color(0xFF004A40), Color(0xFFFFE54A), Color(0xFFFFE54A)),
  };
  static ReaderPalette of(String name) => all[name] ?? all['midnight']!;
}

/// Contrast ratio as defined by WCAG, from 1 to 21.
double contrast(Color a, Color b) {
  final x = a.computeLuminance() + 0.05, y = b.computeLuminance() + 0.05;
  return x > y ? x / y : y / x;
}

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  Color pick(Color onDark, Color onLight) => dark ? onDark : onLight;
  final text = pick(Tokens.text, Tokens.lightText);
  final quiet = pick(Tokens.secondary, Tokens.lightSecondary);
  final surface = pick(Tokens.surface, Tokens.lightSurface);
  final raised = pick(Tokens.raised, Tokens.lightRaised);
  final line = pick(Tokens.outline, Tokens.lightOutline);
  final primary = pick(Tokens.primary, Tokens.lightPrimary);
  final onPrimary = pick(Tokens.onPrimary, Colors.white);
  final selected = pick(Tokens.selected, Tokens.lightSelected);
  final scheme = (dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: selected,
    onPrimaryContainer: text,
    secondary: pick(Tokens.accent, Tokens.lightAccent),
    onSecondary: pick(Tokens.background, Colors.white),
    secondaryContainer: selected,
    onSecondaryContainer: text,
    surface: pick(Tokens.background, Tokens.lightBackground),
    onSurface: text,
    onSurfaceVariant: quiet,
    surfaceContainerLowest: surface,
    surfaceContainerLow: surface,
    surfaceContainer: surface,
    surfaceContainerHigh: raised,
    surfaceContainerHighest: raised,
    // Control edges need more contrast than decorative lines.
    outline: quiet,
    outlineVariant: line,
  );
  TextStyle style(double size, double height, FontWeight weight, [Color? color]) =>
      TextStyle(fontFamily: Fonts.ui, fontSize: size, height: height / size, fontWeight: weight, color: color ?? text, letterSpacing: 0);
  final type = TextTheme(
    displayMedium: style(44, 52, FontWeight.w300),
    headlineMedium: style(28, 34, FontWeight.w700),
    headlineSmall: style(24, 30, FontWeight.w700),
    titleLarge: style(20, 26, FontWeight.w600),
    titleMedium: style(16, 24, FontWeight.w600),
    titleSmall: style(14, 20, FontWeight.w600),
    bodyLarge: style(16, 24, FontWeight.w400),
    bodyMedium: style(16, 24, FontWeight.w400),
    bodySmall: style(14, 20, FontWeight.w400, quiet),
    labelLarge: style(14, 20, FontWeight.w600),
    labelMedium: style(12, 16, FontWeight.w600),
    labelSmall: style(12, 16, FontWeight.w500, quiet),
  );
  const tap = Size(48, 48);
  final button = style(16, 24, FontWeight.w600).copyWith(color: null);
  final pill = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(tap),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
    textStyle: WidgetStatePropertyAll(
      TextStyle(fontFamily: Fonts.ui, fontSize: button.fontSize, height: button.height, fontWeight: button.fontWeight),
    ),
  );
  // Keeps a floating label inside the filled box.
  final field = UnderlineInputBorder(borderRadius: BorderRadius.circular(Radii.control), borderSide: BorderSide.none);
  return ThemeData(
    colorScheme: scheme,
    fontFamily: Fonts.ui,
    textTheme: type,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: type.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      indicatorColor: selected.withValues(alpha: dark ? 0.7 : 1),
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? primary : quiet)),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => type.labelMedium!.copyWith(color: s.contains(WidgetState.selected) ? primary : quiet),
      ),
    ),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      backgroundColor: raised,
      selectedColor: primary,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.control)),
      labelStyle: type.labelLarge!.copyWith(
        color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? onPrimary : text),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: raised,
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(borderSide: BorderSide(color: primary, width: 2)),
    ),
    listTileTheme: ListTileThemeData(iconColor: quiet, titleTextStyle: type.bodyLarge, subtitleTextStyle: type.bodySmall),
    dividerTheme: DividerThemeData(color: line, space: 24),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: primary, linearTrackColor: line, circularTrackColor: Colors.transparent),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: surface, titleTextStyle: type.titleLarge, contentTextStyle: type.bodyMedium),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    filledButtonTheme: FilledButtonThemeData(style: pill),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: pill.copyWith(side: WidgetStatePropertyAll(BorderSide(color: line, width: 1.5))),
    ),
    textButtonTheme: TextButtonThemeData(style: pill),
  );
}

extension L10n on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get type => Theme.of(this).textTheme;
  bool get reducedMotion => MediaQuery.disableAnimationsOf(this);
}

/// Scrollable bottom sheet that stays usable with very large text.
Future<T?> showAppSheet<T>(BuildContext context, {required String title, required List<Widget> children}) => showModalBottomSheet<T>(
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

/// A headline, already large, that grows less than other text so that single
/// words are not split over two lines.
class Headline extends StatelessWidget {
  const Headline(this.text, {super.key, this.style, this.textAlign});
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.5,
    child: Text(text, style: style ?? context.type.headlineSmall, textAlign: textAlign),
  );
}

/// Heading of a part of a screen.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.hint});
  final String text;
  final String? hint;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 32, bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Semantics(header: true, child: Text(text, style: context.type.titleLarge)),
        if (hint != null) Text(hint!, style: context.type.bodySmall),
      ],
    ),
  );
}

/// App bar for the four main tabs, with a large title and an optional line below.
AppBar mainAppBar(BuildContext context, String title, {List<Widget>? actions}) => AppBar(
  toolbarHeight: 68,
  titleSpacing: 20,
  // Shrinks rather than losing letters when large text meets several buttons.
  title: FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(title, style: context.type.headlineMedium),
  ),
  actions: actions == null ? null : [...actions, const SizedBox(width: 8)],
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
