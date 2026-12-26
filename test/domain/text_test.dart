import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/text/segmentation.dart';

List<String> split(String t) => [for (final s in splitSentences(t)) t.substring(s.start, s.end)];

void main() {
  test('counts words across scripts and punctuation', () {
    expect(countWords("Don't stop — it's well-known."), 4);
    expect(countWords("Zo'n één-tweetje, 's avonds"), 4);
    expect(countWords('שלום עולם 42'), 3);
    expect(countWords('日本語'), 3);
    expect(countWords('cafe\u0301 😀'), 1);
    expect(countWords(' \n '), 0);
  });

  test('splitting a range never counts a word twice', () {
    const t = 'alpha beta gamma';
    final s = wordStarts(t);
    for (var i = 0; i <= t.length; i++) {
      expect(wordsInRange(s, 0, i) + wordsInRange(s, i, t.length), 3);
    }
  });

  test('splits sentences, respecting English and Dutch abbreviations', () {
    expect(split('Dr. Smith left. He ran!'), ['Dr. Smith left.', 'He ran!']);
    expect(split('Neem bijv. thee, enz. en ga. Dhr. Jansen wacht.'), ['Neem bijv. thee, enz. en ga.', 'Dhr. Jansen wacht.']);
    expect(split('“Stop!” she said. “Why?”'), ['“Stop!” she said.', '“Why?”']);
    expect(split('It cost 3.50 today. J. K. Rowe agreed.'), ['It cost 3.50 today.', 'J. K. Rowe agreed.']);
    expect(split('He said no. Then he left.'), ['He said no.', 'Then he left.']);
    expect(split('Title\nBody text'), ['Title', 'Body text']);
    expect(split(''), isEmpty);
  });

  test('chunks long sentences without losing text', () {
    final t = List.filled(100, 'woord').join(' ');
    final c = chunk(t, TextSpanRange(0, t.length), 50);
    expect(c.every((r) => r.length <= 50), isTrue);
    expect(c.map((r) => t.substring(r.start, r.end)).join(' '), t);
  });

  test('merges ranges', () {
    expect(mergeRanges(const [TextSpanRange(5, 9), TextSpanRange(0, 3), TextSpanRange(3, 6), TextSpanRange(12, 12)]), const [
      TextSpanRange(0, 9),
    ]);
  });
}
