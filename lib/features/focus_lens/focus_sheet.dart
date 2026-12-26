import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/settings/focus_settings.dart';
import '../../core/theme/app_theme.dart';
import '../narration/narration_bar.dart' show LabeledSlider;
import '../reader/reader_sheets.dart' show PaletteChoice;

/// Focus lens options of one book.
class FocusPanel extends ConsumerWidget {
  const FocusPanel({super.key, required this.bookId});
  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final notifier = ref.read(prefsProvider.notifier);
    final s = prefs.focus(bookId);
    final limit = ReaderPalette.of(prefs.reader(bookId).palette).dimLimit;
    void set(String key, Object value) => notifier.put('focus:$bookId', s.change(key, value).toJson());
    Widget toggle(String label, String key, bool value, [String? hint]) => SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: hint == null ? null : Text(hint),
      value: value,
      onChanged: (v) => set(key, v),
    );
    // Side by side when there is room, below each other with large text.
    final wide = MediaQuery.textScalerOf(context).scale(1) < 1.4;
    final modes = [
      for (final (mode, name, hint) in [
        (FocusMode.line, l.focusLine, l.lineCount(1)),
        (FocusMode.window, l.focusWindow, l.lineCount(s.lines)),
        (FocusMode.ruler, l.focusRuler, l.focusRulerHint),
      ])
        _ModeCard(mode: mode, name: name, hint: hint, selected: s.mode == mode, onTap: () => set('mode', mode.name)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        toggle(l.showLens, 'on', s.on, l.focusLensHint),
        if (s.on) ...[
          const SizedBox(height: 8),
          if (wide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [for (final m in modes) Expanded(child: m)],
              ),
            )
          else
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: modes),
          const SizedBox(height: 16),
          if (s.mode == FocusMode.window)
            LabeledSlider(
              label: l.windowSize,
              value: s.lines.toDouble(),
              min: 1,
              max: 7,
              divisions: 6, //
              format: (v) => l.lineCount(v.round()),
              onChanged: (v) => set('lines', v.round()),
            ),
          if (s.mode != FocusMode.ruler) ...[
            LabeledSlider(
              label: l.dimming,
              value: s.dimming,
              min: 0,
              max: FocusSettings.maxDimming,
              divisions: 16, //
              format: (v) => '${(v * 100).round()}%',
              onChanged: (v) => set('dimming', v),
            ),
            if (s.dimming > limit) Text(l.dimLimited((limit * 100).round()), style: context.type.bodySmall),
          ],
          LabeledSlider(
            label: l.readingPace,
            value: s.wpm.toDouble(),
            min: 80,
            max: 600,
            divisions: 52, //
            format: (v) => l.wpm(v.round()),
            onChanged: (v) => set('wpm', v.round()),
          ),
          toggle(l.autoMove, 'auto', s.auto, l.autoMoveHint),
          if (s.auto) ...[
            toggle(l.pauseOnTouch, 'pauseOnTouch', s.pauseOnTouch),
            toggle(l.sentencePause, 'sentencePause', s.sentencePause),
            toggle(l.askNextChapter, 'askNextChapter', s.askNextChapter, l.askNextChapterHint),
          ],
          const Divider(),
          toggle(l.enlargeLine, 'enlarge', s.enlarge),
          toggle(l.haptics, 'haptics', s.haptics),
          const SizedBox(height: 8),
          PaletteChoice(bookId: bookId),
        ],
        const SizedBox(height: 8),
        Text(l.focusPerBook, style: context.type.bodySmall),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => notifier.put('focus:$bookId', const FocusSettings().toJson()),
            icon: const Icon(Icons.restart_alt),
            label: Text(l.resetLens),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(l.done)),
      ],
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.mode, required this.name, required this.hint, required this.selected, required this.onTap});
  final FocusMode mode;
  final String name;
  final String hint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: Material(
      color: selected ? context.colors.primaryContainer : context.colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(Radii.control),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.control),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.control),
            // Not by colour alone.
            border: Border.all(color: selected ? context.colors.primary : Colors.transparent, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomPaint(size: const Size(64, 34), painter: _Preview(mode, context.colors)),
              const SizedBox(height: 8),
              Text(name, style: context.type.titleSmall),
              Text(hint, style: context.type.bodySmall),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Five small lines of "text" with the lens on them.
class _Preview extends CustomPainter {
  _Preview(this.mode, this.colors);
  final FocusMode mode;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final focus = switch (mode) {
      FocusMode.window => (1, 3),
      _ => (2, 2),
    };
    final step = size.height / 5;
    final paint = Paint();
    if (mode != FocusMode.ruler) {
      canvas.drawRRect(
        RRect.fromLTRBR(0, focus.$1 * step, size.width, (focus.$2 + 1) * step, const Radius.circular(3)),
        paint..color = colors.primary.withValues(alpha: 0.3),
      );
    }
    for (var i = 0; i < 5; i++) {
      final inside = mode == FocusMode.ruler || (i >= focus.$1 && i <= focus.$2);
      final y = (i + 0.5) * step;
      canvas.drawRRect(
        RRect.fromLTRBR(5, y - 1, size.width * (i.isEven ? 0.92 : 0.8), y + 1, const Radius.circular(1)),
        paint..color = colors.onSurface.withValues(alpha: inside ? 0.9 : 0.4),
      );
    }
    if (mode == FocusMode.ruler) canvas.drawRect(Rect.fromLTRB(0, 3 * step - 1, size.width, 3 * step + 0.5), paint..color = colors.primary);
  }

  @override
  bool shouldRepaint(_Preview old) => old.mode != mode || old.colors != colors;
}
