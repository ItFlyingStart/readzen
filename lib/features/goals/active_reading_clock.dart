/// The single source of truth for active reading time.
///
/// Time only accrues while nothing pauses it and the reader has interacted
/// within [inactivity]. It uses a monotonic source, so clock changes on the
/// device cannot add or remove reading time.
class ActiveReadingClock {
  ActiveReadingClock(this._now, {this.inactivity = const Duration(minutes: 3)});

  factory ActiveReadingClock.system() {
    final watch = Stopwatch()..start();
    return ActiveReadingClock(() => watch.elapsed);
  }

  final Duration Function() _now;
  final Duration inactivity;
  final _pauses = <Object>{'notStarted'};
  Duration _total = Duration.zero;
  Duration? _since;
  Duration _lastActivity = Duration.zero;

  bool get isPaused => _pauses.isNotEmpty;

  Duration get elapsed => _total + _running();

  Duration _running() {
    final since = _since;
    if (since == null) return Duration.zero;
    final limit = _lastActivity + inactivity;
    final now = _now();
    final end = now < limit ? now : limit;
    return end > since ? end - since : Duration.zero;
  }

  void start() => resume('notStarted');

  void pause(Object reason) {
    if (_pauses.isEmpty) {
      _total += _running();
      _since = null;
    }
    _pauses.add(reason);
  }

  void resume(Object reason) {
    if (!_pauses.remove(reason) || _pauses.isNotEmpty) return;
    _since = _lastActivity = _now();
  }

  /// Records interaction. Idle time beyond [inactivity] is not credited.
  void activity() {
    if (_since != null) {
      _total += _running();
      _since = _now();
    }
    _lastActivity = _now();
  }
}
