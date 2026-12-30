import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/settings/prefs.dart';
import '../../core/system/system_channel.dart';
import '../../core/theme/app_theme.dart';
import 'narration_controller.dart';

class NarrationBar extends ConsumerWidget {
  const NarrationBar({super.key, required this.controller, required this.language, required this.onPlay});
  final NarrationController controller;
  final String language;

  /// Starts again after the end or an error.
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final c = controller;
    final rate = ref.watch(prefsProvider).narration(language).rate;
    final status = switch (c.state) {
      NarrationState.initializing => l.preparingVoice,
      NarrationState.error => c.problem == NarrationProblem.noVoice ? l.noOfflineVoice(languageName(context, language)) : l.speechFailed,
      NarrationState.completed => l.narrationDone,
      _ => l.offlineVoice(languageName(context, language)),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(Icons.headphones, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(liveRegion: true, child: Text(status, style: context.type.bodySmall)),
            ),
            IconButton(tooltip: l.stopNarration, onPressed: c.stop, icon: const Icon(Icons.close)),
          ],
        ),
        if (c.state == NarrationState.error)
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonal(
                onPressed: () async {
                  final ok = await SystemChannel.openTtsSettings();
                  if (!ok && context.mounted) toast(context, l.openTtsManually);
                },
                child: Text(l.voiceSettingsAndroid),
              ),
              TextButton(onPressed: onPlay, child: Text(l.tryAgain)),
              TextButton(onPressed: c.stop, child: Text(l.readWithLens)),
            ],
          )
        else
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(tooltip: l.previousSentence, onPressed: () => c.seek(-1), icon: const Icon(Icons.skip_previous)),
              IconButton.filled(
                tooltip: c.speaking ? l.pause : l.play,
                iconSize: 30,
                onPressed: c.speaking ? c.pause : (c.state == NarrationState.paused ? c.resume : onPlay),
                icon: Icon(c.speaking ? Icons.pause : Icons.play_arrow),
              ),
              IconButton(tooltip: l.nextSentence, onPressed: () => c.seek(1), icon: const Icon(Icons.skip_next)),
              IconButton(tooltip: l.repeatSentence, onPressed: () => c.seek(0), icon: const Icon(Icons.replay)),
              TextButton(
                onPressed: () => showAppSheet<void>(context, title: l.voiceAndSpeed, children: [_VoiceSettings(c, language)]),
                child: Text(l.speedValue(rate.toStringAsFixed(1))),
              ),
            ],
          ),
      ],
    );
  }
}

String languageName(BuildContext context, String code) => switch (code) {
  'en' => context.l.english,
  'nl' => context.l.dutch,
  _ => code.isEmpty ? context.l.otherLanguage : code,
};

class _VoiceSettings extends ConsumerWidget {
  const _VoiceSettings(this.controller, this.language);
  final NarrationController controller;
  final String language;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final p = prefs.narration(language);
    Future<void> put(NarrationPrefs v) => ref.read(prefsProvider.notifier).put('narration:$language', v.toJson());
    NarrationPrefs copy({String? voice, double? rate, double? pitch, double? volume}) =>
        NarrationPrefs(voice: voice ?? p.voice, rate: rate ?? p.rate, pitch: pitch ?? p.pitch, volume: volume ?? p.volume);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledSlider(
          label: l.speed,
          value: p.rate,
          min: 0.5,
          max: 2,
          divisions: 15,
          format: (v) => l.speedValue(v.toStringAsFixed(1)),
          onChanged: (v) => put(copy(rate: v)),
          onEnd: controller.reload,
        ),
        LabeledSlider(
          label: l.pitch,
          value: p.pitch,
          min: 0.5,
          max: 1.5,
          divisions: 10,
          format: (v) => v.toStringAsFixed(1),
          onChanged: (v) => put(copy(pitch: v)),
          onEnd: controller.reload,
        ),
        LabeledSlider(
          label: l.volume,
          value: p.volume,
          min: 0,
          max: 1,
          divisions: 10,
          format: (v) => '${(v * 100).round()}%',
          onChanged: (v) => put(copy(volume: v)),
          onEnd: controller.reload,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.followSpeech),
          value: prefs.followSpeech,
          onChanged: (v) => ref.read(prefsProvider.notifier).put('followSpeech', v),
        ),
        Text(l.voice, style: context.type.titleSmall),
        for (final v in controller.voices)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(v.speaker == null ? v.name : l.naturalVoice(v.speaker! + 1)),
            subtitle: Text(v.speaker == null ? v.locale : (v.speaker! < 5 ? l.higherVoice : l.lowerVoice)),
            trailing: v.name == controller.voice?.name ? const Icon(Icons.check) : null,
            selected: v.name == controller.voice?.name,
            onTap: () async {
              await put(copy(voice: v.name));
              await controller.reload();
            },
          ),
      ],
    );
  }
}

class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.format,
    required this.onChanged,
    this.onEnd,
  });
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) format;
  final ValueChanged<double> onChanged;
  final VoidCallback? onEnd;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label: ${format(value)}'),
      Semantics(
        label: label,
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          label: format(value),
          semanticFormatterCallback: format,
          onChanged: onChanged,
          onChangeEnd: onEnd == null ? null : (_) => onEnd!(),
        ),
      ),
    ],
  );
}
