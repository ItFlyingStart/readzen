import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import 'dictionary.dart';

/// Meanings of the selected word, below the text.
class WordPanel extends ConsumerWidget {
  const WordPanel({super.key, required this.word, required this.onSay, required this.onWikipedia});
  final String word;
  final void Function(String word) onSay;
  final void Function(String word) onWikipedia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final result = ref.watch(wordProvider(word));
    final entries = result.value ?? const <WordEntry>[];
    final quiet = context.type.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(tooltip: l.sayWord, icon: const Icon(Icons.volume_up_outlined), onPressed: () => onSay(word)),
            Expanded(
              child: Text(word, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.titleMedium),
            ),
            TextButton(onPressed: () => onWikipedia(word), child: const Text('Wikipedia')),
          ],
        ),
        Flexible(
          child: ListView(
            key: ValueKey(word),
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: [
              if (!result.isLoading && entries.isEmpty) Text(l.noMeaning, style: quiet),
              for (final e in entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 2),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: e.word,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (e.sound != null) TextSpan(text: '  /${e.sound}/'),
                        TextSpan(
                          text:
                              '  ${switch (e.part) {
                                PartOfSpeech.noun => l.noun,
                                PartOfSpeech.verb => l.verb,
                                PartOfSpeech.adjective => l.adjective,
                                PartOfSpeech.adverb => l.adverb,
                              }}',
                          style: quiet,
                        ),
                      ],
                    ),
                  ),
                ),
                for (final (i, m) in e.meanings.indexed) ...[
                  Padding(padding: const EdgeInsets.only(top: 4), child: Text('${i + 1}. ${m.text}')),
                  for (final x in m.examples)
                    Padding(
                      padding: const EdgeInsets.only(left: 18, top: 2),
                      child: Text('“$x”', style: quiet),
                    ),
                ],
              ],
              if (entries.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Open English WordNet 2026, CC BY 4.0',
                    style: context.type.labelSmall?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
