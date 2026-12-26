import 'dart:math' as math;
import 'dart:typed_data';

import '../../core/text/segmentation.dart';

enum WordResult { match, uncertain, substituted, omitted }

class AssessedWord {
  const AssessedWord(this.range, this.result, {this.heard});

  /// Range in the reference text.
  final TextSpanRange range;
  final WordResult result;

  /// What the recognizer wrote for this word, when it differs.
  final String? heard;

  Map<String, Object?> toJson() => {'s': range.start, 'e': range.end, 'r': result.name, if (heard != null) 'h': heard};
  static AssessedWord fromJson(Map<String, dynamic> j) => AssessedWord(
    TextSpanRange(j['s'] as int, j['e'] as int),
    WordResult.values.byName(j['r'] as String),
    heard: j['h'] as String?,
  );
}

class Alignment {
  const Alignment(this.words, this.repeated, this.extra);
  final List<AssessedWord> words;
  final List<String> repeated;
  final List<String> extra;

  int count(WordResult r) => words.where((w) => w.result == r).length;

  /// Share of words heard as written. Uncertain words are left out of both sides.
  double? get accuracy {
    final judged = words.length - count(WordResult.uncertain);
    return judged == 0 ? null : count(WordResult.match) / judged;
  }
}

String normalizeWord(String w) => w.toLowerCase().replaceAll(RegExp("[’'‑\\-]"), '');

int editDistance(String a, String b) {
  var prev = List.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      cur[j] = math.min(
        math.min(prev[j] + 1, cur[j - 1] + 1),
        prev[j - 1] + (a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1),
      );
    }
    prev = cur;
  }
  return prev[b.length];
}

/// Recognizers often spell names and inflections slightly differently, and
/// write numbers as digits. Such differences say little about the reader.
bool _uncertain(String ref, String heard) {
  final digits = RegExp(r'\d');
  if (digits.hasMatch(ref) != digits.hasMatch(heard)) return true;
  final longest = math.max(ref.length, heard.length);
  return longest >= 4 && editDistance(ref, heard) <= (longest >= 8 ? 2 : 1);
}

/// Aligns a transcript with the reference text, word by word.
Alignment alignWords(String reference, String transcript) {
  final refRanges = words(reference).toList();
  final ref = [for (final r in refRanges) normalizeWord(reference.substring(r.start, r.end))];
  final hypRaw = [for (final r in words(transcript)) transcript.substring(r.start, r.end)];
  final hyp = [for (final w in hypRaw) normalizeWord(w)];
  final n = ref.length, m = hyp.length;
  final cost = List.generate(n + 1, (_) => Int32List(m + 1));
  int sub(int i, int j) => ref[i] == hyp[j] ? 0 : (_uncertain(ref[i], hyp[j]) ? 2 : 3);
  for (var i = 1; i <= n; i++) {
    cost[i][0] = i * 2;
  }
  for (var j = 1; j <= m; j++) {
    cost[0][j] = j * 2;
  }
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      cost[i][j] = math.min(
        cost[i - 1][j - 1] + sub(i - 1, j - 1),
        math.min(cost[i - 1][j], cost[i][j - 1]) + 2,
      );
    }
  }
  final out = <AssessedWord>[];
  final inserted = <int>[];
  var i = n, j = m;
  while (i > 0 || j > 0) {
    if (i > 0 && j > 0 && cost[i][j] == cost[i - 1][j - 1] + sub(i - 1, j - 1)) {
      i--;
      j--;
      final same = ref[i] == hyp[j];
      out.add(
        AssessedWord(
          refRanges[i],
          same ? WordResult.match : (_uncertain(ref[i], hyp[j]) ? WordResult.uncertain : WordResult.substituted),
          heard: same ? null : hypRaw[j],
        ),
      );
    } else if (i > 0 && cost[i][j] == cost[i - 1][j] + 2) {
      i--;
      out.add(AssessedWord(refRanges[i], WordResult.omitted));
    } else {
      j--;
      inserted.add(j);
    }
  }
  final repeated = <String>[], extra = <String>[];
  for (final k in inserted.reversed) {
    // Said again within the last or next three words: a repetition.
    var again = false;
    for (var d = 1; d <= 3 && !again; d++) {
      again = (k - d >= 0 && hyp[k - d] == hyp[k]) || (k + d < m && hyp[k + d] == hyp[k]);
    }
    (again ? repeated : extra).add(hypRaw[k]);
  }
  return Alignment(out.reversed.toList(), repeated, extra);
}

class SpeechActivity {
  const SpeechActivity(this.duration, this.speech, this.pauses, this.noisy);
  final Duration duration;

  /// Regions with speech, in seconds.
  final List<(double, double)> speech;

  /// Lengths of silences between speech, in seconds.
  final List<double> pauses;
  final bool noisy;

  double get speechSpan => speech.isEmpty ? 0 : speech.last.$2 - speech.first.$1;
}

/// Finds speech and pauses from loudness alone, so pace and pauses do not
/// depend on the recognizer.
SpeechActivity detectSpeech(Float32List samples, int rate, {double minPause = 0.35}) {
  const frameSeconds = 0.02;
  final frame = (rate * frameSeconds).round();
  final count = samples.length ~/ frame;
  final duration = Duration(milliseconds: rate == 0 ? 0 : samples.length * 1000 ~/ rate);
  if (count == 0) return SpeechActivity(duration, const [], const [], false);
  final db = Float64List(count);
  for (var f = 0; f < count; f++) {
    var sum = 0.0;
    for (var i = f * frame; i < (f + 1) * frame; i++) {
      sum += samples[i] * samples[i];
    }
    db[f] = 10 * math.log(sum / frame + 1e-10) / math.ln10;
  }
  final sorted = Float64List.fromList(db)..sort();
  final floor = sorted[(count * 0.1).floor()];
  final loud = sorted[math.min(count - 1, (count * 0.95).floor())];
  if (loud < -50) return SpeechActivity(duration, const [], const [], false);
  final contrast = loud - floor;
  // Little contrast means either constant noise or speech without any gap.
  final threshold = contrast < 10 ? floor - 1 : floor + math.max(6, contrast * 0.35);
  final speech = <(double, double)>[];
  for (var f = 0; f < count; f++) {
    if (db[f] <= threshold) continue;
    final s = f * frameSeconds, e = s + frameSeconds;
    if (speech.isNotEmpty && s - speech.last.$2 < minPause) {
      speech[speech.length - 1] = (speech.last.$1, e);
    } else {
      speech.add((s, e));
    }
  }
  return SpeechActivity(duration, speech, [
    for (var i = 1; i < speech.length; i++) speech[i].$1 - speech[i - 1].$2,
  ], contrast < 15);
}

/// Cuts audio into pieces of at most [maxSeconds], preferably inside pauses.
List<(int, int)> splitForRecognizer(SpeechActivity a, int length, int rate, {double maxSeconds = 28}) {
  final cuts = [for (var i = 1; i < a.speech.length; i++) (a.speech[i - 1].$2 + a.speech[i].$1) / 2];
  final total = length / rate;
  final out = <(int, int)>[];
  var start = 0.0;
  while (total - start > maxSeconds) {
    final end = cuts.where((c) => c > start + 1 && c <= start + maxSeconds).lastOrNull ?? start + maxSeconds;
    out.add(((start * rate).round(), (end * rate).round()));
    start = end;
  }
  out.add(((start * rate).round(), length));
  return out;
}

enum Limitation { shortClip, noise, noSpeech }

class ReadingAssessment {
  const ReadingAssessment({
    required this.alignment,
    required this.wordsPerMinute,
    required this.pauses,
    required this.duration,
    required this.limitations,
  });
  final Alignment alignment;
  final double? wordsPerMinute;
  final List<double> pauses;
  final Duration duration;
  final Set<Limitation> limitations;

  double get completion => alignment.words.isEmpty
      ? 0
      : 1 - alignment.count(WordResult.omitted) / alignment.words.length;

  Map<String, Object?> toJson() => {
    'words': [for (final w in alignment.words) w.toJson()],
    'repeated': alignment.repeated,
    'extra': alignment.extra,
    'wpm': wordsPerMinute,
    'pauses': pauses,
    'ms': duration.inMilliseconds,
    'limits': [for (final l in limitations) l.name],
  };
}

ReadingAssessment assess(String reference, String transcript, SpeechActivity activity) {
  final alignment = alignWords(reference, transcript);
  final spoken = countWords(transcript);
  return ReadingAssessment(
    alignment: alignment,
    wordsPerMinute: activity.speechSpan < 2 || spoken < 3 ? null : spoken * 60 / activity.speechSpan,
    pauses: activity.pauses,
    duration: activity.duration,
    limitations: {
      if (activity.speech.isEmpty || spoken == 0) Limitation.noSpeech,
      if (activity.duration.inSeconds < 3 || alignment.words.length < 5) Limitation.shortClip,
      if (activity.noisy) Limitation.noise,
    },
  );
}
