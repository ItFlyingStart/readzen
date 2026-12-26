import 'package:flutter/foundation.dart' show immutable;

@immutable
class TextSpanRange {
  const TextSpanRange(this.start, this.end);
  final int start;
  final int end;
  int get length => end - start;
  bool contains(int offset) => offset >= start && offset < end;
  @override
  bool operator ==(Object other) => other is TextSpanRange && other.start == start && other.end == end;
  @override
  int get hashCode => Object.hash(start, end);
  @override
  String toString() => '[$start,$end)';
}

const _cjk = r'\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}';

/// A word is a run of letters, marks and digits, joined by inner apostrophes or
/// hyphens. Scripts written without spaces count one word per character.
final _word = RegExp(
  '[$_cjk]|(?:(?![$_cjk])[\\p{L}\\p{M}\\p{N}])+(?:[\'’\\-‑](?:(?![$_cjk])[\\p{L}\\p{M}\\p{N}])+)*',
  unicode: true,
);

Iterable<TextSpanRange> words(String text) =>
    _word.allMatches(text).map((m) => TextSpanRange(m.start, m.end));

int countWords(String text) => _word.allMatches(text).length;

/// Start offsets of every word, in order. A word belongs to the range that
/// contains its first character, so splitting a range never counts it twice.
List<int> wordStarts(String text) => [for (final m in _word.allMatches(text)) m.start];

int wordsInRange(List<int> starts, int start, int end) => _lower(starts, end) - _lower(starts, start);

int _lower(List<int> a, int v) {
  var lo = 0, hi = a.length;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    if (a[mid] < v) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo;
}

const _abbreviations = {
  // English
  'mr', 'mrs', 'ms', 'dr', 'prof', 'sr', 'jr', 'st', 'vs', 'etc', 'e.g', 'i.e', 'no', 'vol', 'fig', 'approx',
  // Dutch
  'dhr', 'mevr', 'mw', 'drs', 'ir', 'ing', 'bijv', 'bv', 'enz', 'd.w.z', 'o.a', 'nr', 'blz', 'ca', 'm.b.t',
  't.o.v', 'i.p.v', 'z.g', 'jl', 'a.u.b',
};

/// Abbreviations that commonly also end a sentence.
const _mayEnd = {'etc', 'enz', 'no', 'a.u.b', 'jr', 'sr'};

final _terminator = RegExp(r'''[.!?…。！？]+["'”’»)\]]*''');
final _space = RegExp(r'\s');

/// Splits [text] into trimmed, non-empty sentences. Newlines always end one.
List<TextSpanRange> splitSentences(String text) {
  final out = <TextSpanRange>[];
  void add(int s, int e) {
    while (s < e && _space.hasMatch(text[s])) {
      s++;
    }
    while (e > s && _space.hasMatch(text[e - 1])) {
      e--;
    }
    if (e > s) out.add(TextSpanRange(s, e));
  }

  var lineStart = 0;
  while (lineStart <= text.length) {
    var lineEnd = text.indexOf('\n', lineStart);
    if (lineEnd < 0) lineEnd = text.length;
    var start = lineStart;
    for (final m in _terminator.allMatches(text.substring(lineStart, lineEnd))) {
      final end = lineStart + m.end;
      final dot = lineStart + m.start;
      if (end < lineEnd) {
        final wide = '。！？'.contains(text[dot]);
        if (!wide && !_space.hasMatch(text[end])) continue;
        if (text[dot] == '.' && m.group(0) == '.' && _isAbbreviation(text, start, dot, end, lineEnd)) continue;
        // "Stop!" she said. — a lower-case continuation stays in the sentence.
        if (!wide && _startsLower(text, end, lineEnd)) continue;
      }
      add(start, end);
      start = end;
    }
    add(start, lineEnd);
    lineStart = lineEnd + 1;
  }
  return out;
}

bool _startsLower(String text, int from, int end) {
  var i = from;
  while (i < end && (_space.hasMatch(text[i]) || '"\'“‘«(—–-'.contains(text[i]))) {
    i++;
  }
  if (i >= end) return false;
  final c = text[i];
  return c.toLowerCase() == c && c.toUpperCase() != c;
}

bool _isAbbreviation(String text, int from, int dot, int end, int lineEnd) {
  var s = dot;
  while (s > from && !_space.hasMatch(text[s - 1]) && !'("“‘\''.contains(text[s - 1])) {
    s--;
  }
  final token = text.substring(s, dot).toLowerCase();
  if (token.length == 1 && token.toUpperCase() != token) return token != 'i'; // initials: J. Smith
  if (!_abbreviations.contains(token)) return false;
  if (!_mayEnd.contains(token)) return true;
  if (token == 'no') return RegExp(r'^\s*\d').hasMatch(text.substring(end, lineEnd));
  return _startsLower(text, end, lineEnd);
}

/// Splits a sentence so every piece fits an engine limit, preferring spaces.
List<TextSpanRange> chunk(String text, TextSpanRange r, int max) {
  final out = <TextSpanRange>[];
  var s = r.start;
  while (r.end - s > max) {
    var e = text.lastIndexOf(' ', s + max);
    if (e <= s) {
      e = s + max;
      final c = text.codeUnitAt(e);
      if (c >= 0xDC00 && c <= 0xDFFF) e--;
    }
    out.add(TextSpanRange(s, e));
    s = e;
    while (s < r.end && text[s] == ' ') {
      s++;
    }
  }
  if (s < r.end) out.add(TextSpanRange(s, r.end));
  return out;
}

/// Sorted union of ranges; touching ranges are joined.
List<TextSpanRange> mergeRanges(Iterable<TextSpanRange> ranges) {
  final sorted = ranges.where((r) => r.end > r.start).toList()..sort((a, b) => a.start.compareTo(b.start));
  final out = <TextSpanRange>[];
  for (final r in sorted) {
    if (out.isNotEmpty && r.start <= out.last.end) {
      if (r.end > out.last.end) out[out.length - 1] = TextSpanRange(out.last.start, r.end);
    } else {
      out.add(r);
    }
  }
  return out;
}
