import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/settings/prefs.dart';
import 'package:readzen/core/text/segmentation.dart';
import 'package:readzen/engines/tts/local_tts.dart';
import 'package:readzen/features/narration/narration_controller.dart';

import '../fakes.dart';

const text = 'First one. Second one. Third one.';
NarrationText source(String t) => NarrationText(t, splitSentences(t));
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeTts tts;
  late FakeFocus focus;
  late NarrationController c;
  late List<NarrationText> more;
  TextSpanRange? sentence, word;
  setUp(() {
    tts = FakeTts();
    focus = FakeFocus();
    more = [];
    c = NarrationController(
      tts: tts,
      focus: focus,
      prefs: () => const NarrationPrefs(),
      onSpeech: (s, w) {
        sentence = s;
        word = w;
      },
      nextChapter: () async => more.isEmpty ? null : more.removeAt(0),
      onListened: (_, _) {},
    );
  });

  test('starts at the sentence containing the position and continues', () async {
    await _start(c, 12);
    expect(tts.spoken, ['Second one.']);
    expect(sentence, const TextSpanRange(11, 22));
    expect(tts.prepared, ['Third one.']);
    tts.finish();
    await settle();
    expect(tts.spoken.last, 'Third one.');
    more.add(source('Next chapter.'));
    tts.finish();
    await settle();
    expect(tts.spoken.last, 'Next chapter.');
    tts.finish();
    await settle();
    expect(c.state, NarrationState.completed);
    expect(sentence, isNull);
  });

  test('ignores callbacks from before a seek', () async {
    await _start(c, 0);
    final stale = tts.onWord!;
    c.seek(1);
    c.seek(1);
    await settle();
    expect(tts.spoken.last, 'Third one.');
    stale(0, 5);
    expect(word, isNull);
    tts.onWord!(0, 5);
    expect(word, const TextSpanRange(23, 28));
  });

  test('pause repeats the sentence on resume, and interruptions do not resume', () async {
    await _start(c, 0);
    focus.interrupt!();
    await settle();
    expect(c.state, NarrationState.paused);
    expect(tts.spoken, ['First one.']);
    c.resume();
    await settle();
    expect(tts.spoken, ['First one.', 'First one.']);
    await c.stop();
    expect(c.state, NarrationState.idle);
  });

  test('reports a missing voice and engine failure', () async {
    await c.start(source(text), 0, 'de');
    expect(c.problem, NarrationProblem.noVoice);
    tts.fail = true;
    await c.start(source(text), 0, 'en');
    expect(c.problem, NarrationProblem.engine);
  });

  test('never offers network or missing voices', () {
    Map<String, String> v(String n, String l, String net, [String f = '']) => {
      'name': n,
      'locale': l,
      'network_required': net,
      'features': f,
    };
    final r = filterOfflineVoices([
      v('a', 'nl-NL', '0'), v('b', 'nl-NL', '1'), v('c', 'nl_BE', '0', 'x\tnotInstalled'), v('d', 'nld-NLD', '0'), v('e', 'en-US', '0'), //
      {'name': 'f', 'locale': 'nl-NL'},
    ], 'nl');
    expect([for (final x in r) x.name], ['a', 'd']);
  });
}

Future<void> _start(NarrationController c, int offset) async {
  c.start(source(text), offset, 'en');
  await settle();
}
