import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/core/settings/focus_settings.dart';
import 'package:readzen/core/settings/prefs.dart';
import 'package:readzen/core/text/blocks.dart';
import 'package:readzen/features/focus_lens/focus_lens.dart';
import 'package:readzen/features/reader/chapter_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('defaults and limits', () {
    const d = FocusSettings();
    expect((d.on, d.mode, d.lines, d.dimming, d.wpm, d.auto, d.pauseOnTouch), (true, FocusMode.window, 3, 0.25, 220, false, true));
    final odd = FocusSettings.fromJson(const {'mode': 'future', 'lines': 99, 'dimming': 3, 'wpm': 1, 'on': 'yes'});
    expect((odd.mode, odd.lines, odd.dimming, odd.wpm, odd.on), (FocusMode.window, 7, 0.8, 80, true));
    expect(d.change('mode', 'ruler').count, 1);
    expect(FocusSettings.fromJson(d.change('lines', 5).toJson()).lines, 5);
  });

  test('older lens options carry over, and stay stored for an older version', () {
    const old = {'palette': 'paper', 'fontSize': 22, 'lens': false, 'radius': 2, 'dimming': 0.4, 'wpm': 300, 'haptics': true, 'tint': true};
    const p = Prefs({'reader': old});
    final f = p.focus(1);
    expect((f.on, f.lines, f.dimming, f.wpm, f.haptics), (false, 5, 0.4, 300, true));
    expect((p.reader(1).palette, p.reader(1).fontSize), ('paper', 22));
    expect(p.readerJson(1), old);
    // What nobody chose gets the new defaults.
    final untouched = const Prefs({
      'reader': {'lens': true, 'radius': 1, 'dimming': 0.6, 'wpm': 180},
    }).focus(1);
    expect((untouched.lines, untouched.dimming, untouched.wpm), (3, 0.25, 220));
    // Own settings of the book win.
    expect(
      const Prefs({
        'reader': old,
        'focus:1': {'lines': 1},
      }).focus(1).on,
      isTrue,
    );
  });

  test('time on a line follows words, pace and sentence ends', () {
    const s = FocusSettings(wpm: 200);
    expect(dwell(10, s), const Duration(seconds: 3));
    expect(dwell(10, s, sentenceEnd: true), const Duration(milliseconds: 3350));
    expect(dwell(10, s.change('sentencePause', false), sentenceEnd: true), const Duration(seconds: 3));
    expect(dwell(0, s), const Duration(milliseconds: 400));
  });

  test('a window spans paragraphs, but not a picture, and ends with the text', () {
    const text = 'one\ntwo\n\nthree\nfour';
    final l = ChapterLayout(
      text: text,
      width: 390,
      typography: const ReaderTypography(),
      source: const [
        TextBlock(BlockType.paragraph, 0, 3),
        TextBlock(BlockType.paragraph, 4, 7),
        TextBlock(BlockType.separator, 8, 8),
        TextBlock(BlockType.paragraph, 9, 14),
        TextBlock(BlockType.paragraph, 15, 19),
      ],
    );
    expect(l.lines, hasLength(4));
    expect([lensEnd(l, 0, 3), lensEnd(l, 2, 3), lensEnd(l, 3, 7), lensEnd(l, 0, 1)], [1, 3, 3, 0]);
    l.dispose();
  });
}
