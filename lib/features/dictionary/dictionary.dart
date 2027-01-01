import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PartOfSpeech { noun, verb, adjective, adverb }

class Meaning {
  const Meaning(this.text, this.examples);
  final String text;
  final List<String> examples;
}

class WordEntry {
  const WordEntry(this.word, this.part, this.sound, this.meanings);

  /// The basic form, such as `star` for "stars".
  final String word;
  final PartOfSpeech part;

  /// Pronunciation in phonetic signs, when known.
  final String? sound;
  final List<Meaning> meanings;
}

/// English meanings that come with the app. Made by tool/dictionary.py.
class Dictionary {
  Dictionary(this._assets);
  final AssetBundle _assets;

  /// Text that can be looked up: at most four words, in small letters. Else null.
  static String? wordIn(String text) {
    final word = text
        .replaceAll('\u00ad', '')
        .replaceAll('’', "'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true), '');
    return word.isEmpty || word.length > 50 || ' '.allMatches(word).length > 3 ? null : word.toLowerCase();
  }

  /// Entries for [word] and for the words of which it is a form.
  Future<List<WordEntry>> lookUp(String word) async {
    final plain = word.endsWith("'s") ? word.substring(0, word.length - 2) : word;
    for (final w in {word, plain}) {
      final own = await _read(w);
      final found = [...own.entries];
      for (final lemma in own.formOf) {
        found.addAll((await _read(lemma)).entries);
      }
      if (own.formOf.isEmpty) {
        final parts = {for (final e in found) e.part};
        for (final (part, bases) in _bases(w)) {
          // "faster" is enough by itself; "meeting" is also a form of "meet".
          if (parts.contains(part) || (part == PartOfSpeech.adjective && own.entries.isNotEmpty)) continue;
          for (final base in bases) {
            final entries = (await _read(base)).entries.where((e) => e.part == part);
            if (entries.isEmpty) continue;
            found.addAll(entries);
            break;
          }
        }
      }
      if (found.isNotEmpty) return found;
    }
    return const [];
  }

  Future<({List<WordEntry> entries, List<String> formOf})> _read(String word) async {
    final file = shardOf(word).toRadixString(16).padLeft(2, '0');
    final data = await _assets.load('assets/dictionary/en/$file.bin');
    final all = jsonDecode(utf8.decode(gzip.decode(Uint8List.sublistView(data)))) as Map<String, dynamic>;
    final found = all[word] as Map<String, dynamic>? ?? const {};
    return (
      entries: [
        for (final e in found['e'] as List? ?? const [])
          WordEntry(
            e['w'] as String,
            switch (e['p']) {
              'n' => PartOfSpeech.noun,
              'v' => PartOfSpeech.verb,
              'a' => PartOfSpeech.adjective,
              _ => PartOfSpeech.adverb,
            },
            e['s'] as String?,
            [
              for (final m in e['m'] as List) Meaning(m[0] as String, [for (final x in (m as List).skip(1)) x as String]),
            ],
          ),
      ],
      formOf: [for (final f in found['f'] as List? ?? const []) f as String],
    );
  }

  /// FNV-1a, as in tool/dictionary.py.
  static int shardOf(String word) {
    var h = 0x811C9DC5;
    for (final byte in utf8.encode(word)) {
      h = ((h ^ byte) * 0x01000193) & 0xFFFFFFFF;
    }
    return h % 256;
  }

  /// Possible basic forms of a regular form, the likeliest first.
  static List<(PartOfSpeech, List<String>)> _bases(String w) {
    String cut(int n) => w.substring(0, w.length - n);
    List<String> stems(String s) {
      if (s.length < 2) return const [];
      final doubled = s.length > 2 && s[s.length - 1] == s[s.length - 2];
      return [
        if (s.endsWith('i')) '${s.substring(0, s.length - 1)}y',
        // "hoping" is from "hope", "stopped" from "stop" and "calling" from "call".
        if (RegExp(r'[^aeiou][aeiou][^aeiouwxy]$').hasMatch(s)) ...[
          '${s}e',
          s,
        ] else ...[
          s,
          if (doubled) s.substring(0, s.length - 1),
          '${s}e',
        ],
      ];
    }

    if (w.length < 4) return const [];
    if (w.endsWith('s') && !w.endsWith('ss')) {
      final bases = [if (w.endsWith('ies')) '${cut(3)}y', cut(1), if (w.endsWith('es')) cut(2)];
      return [(PartOfSpeech.noun, bases), (PartOfSpeech.verb, bases)];
    }
    if (w.endsWith('ing')) return [(PartOfSpeech.verb, stems(cut(3)))];
    if (w.endsWith('ed')) return [(PartOfSpeech.verb, stems(cut(2)))];
    if (w.endsWith('er')) return [(PartOfSpeech.adjective, stems(cut(2)))];
    if (w.endsWith('est')) return [(PartOfSpeech.adjective, stems(cut(3)))];
    return const [];
  }
}

final dictionaryProvider = Provider((_) => Dictionary(rootBundle));
final wordProvider = FutureProvider.autoDispose.family<List<WordEntry>, String>((ref, word) => ref.watch(dictionaryProvider).lookUp(word));
