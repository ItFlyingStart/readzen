import 'dart:math' as math;

import '../../core/text/segmentation.dart';

/// Decides which text counts as read.
///
/// Text is only credited when enough active time has passed to have read it at
/// [maxWordsPerMinute]. This makes flinging through a chapter count for nothing.
class ReadingTracker {
  ReadingTracker({required this.activeTime, required this.onRead, this.maxWordsPerMinute = 600});

  final Duration Function() activeTime;
  final void Function(TextSpanRange range, int words) onRead;
  final int maxWordsPerMinute;

  List<int> _starts = const [];
  double _allowance = 0;
  Duration _last = Duration.zero;
  TextSpanRange? _visible;
  TextSpanRange? _line;

  /// The lens was put down here and has not moved on yet, so the time since then
  /// may as well have been spent on the page around it.
  bool _resting = false;

  void openChapter(List<int> starts) {
    _starts = starts;
    _visible = _line = null;
    _allowance = 0;
    _last = activeTime();
  }

  int _words(TextSpanRange r) => wordsInRange(_starts, r.start, r.end);

  void _accrue(int cap) {
    final now = activeTime();
    _allowance = math.min(cap.toDouble(), _allowance + (now - _last).inMicroseconds * maxWordsPerMinute / 6e7);
    _last = now;
  }

  bool _credit(TextSpanRange r, int cap) {
    _accrue(math.max(cap, _words(r)));
    final n = _words(r);
    if (n == 0 || _allowance < n) return false;
    _allowance -= n;
    onRead(r, n);
    return true;
  }

  /// Lens mode: a line counts when the lens leaves it for the next one.
  ///
  /// [slack] is how many words of time may be saved up; a lens of several lines
  /// needs more, because its lines are left all at once.
  void lensAt(TextSpanRange line, {required bool sequential, int slack = 40}) {
    final previous = _line;
    _visible = null;
    if (previous == line) return;
    _line = line;
    _resting = previous == null || !sequential;
    if (_resting) {
      _allowance = 0;
      _last = activeTime();
      return;
    }
    _credit(previous!, slack);
  }

  /// Free reading: text counts when the page is turned.
  void visible(TextSpanRange range) {
    final previous = _visible;
    final resting = _line != null && _resting;
    _line = null;
    if (previous == range) return;
    _visible = range;
    if (previous == null && resting) return; // the clock runs since the lens was put down
    if (previous == null || range.start >= previous.end || range.end <= previous.start) {
      if (previous != null && range.start >= previous.end) _credit(previous, _words(previous));
      _allowance = 0;
      _last = activeTime();
      return;
    }
    if (range.start > previous.start) {
      _credit(TextSpanRange(previous.start, range.start), _words(previous));
    }
  }

  /// The reader finished the chapter: credit what is still on screen, which is
  /// the whole [page] unless it was being read with the lens.
  void finish([TextSpanRange? page]) {
    if (page != null && (_line == null || _resting)) visible(page);
    final rest = _line ?? _visible;
    if (rest != null) _credit(rest, _words(rest));
    _line = _visible = null;
  }
}
