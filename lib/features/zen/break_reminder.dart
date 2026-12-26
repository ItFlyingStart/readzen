/// Decides when to offer an eye break, from active reading time only.
class BreakReminder {
  BreakReminder({required this.enabled, required this.interval});
  bool enabled;
  Duration interval;
  static const snoozeTime = Duration(minutes: 5);

  Duration _next = Duration.zero;
  bool _armed = false;
  bool _open = false;

  /// Returns true once when a reminder is due.
  bool onActive(Duration total) {
    if (!enabled) return _armed = false;
    if (!_armed) {
      _armed = true;
      _next = total + interval;
    }
    if (_open || total < _next) return false;
    return _open = true;
  }

  void _restart(Duration total, Duration wait) {
    _open = false;
    _armed = true;
    _next = total + wait;
  }

  void snooze(Duration total) => _restart(total, snoozeTime);
  void dismiss(Duration total) => _restart(total, interval);
  void completed(Duration total) => _restart(total, interval);
}

/// Countdown for a break, on a monotonic source.
class BreakTimer {
  BreakTimer(this.duration, this._now);
  final Duration duration;
  final Duration Function() _now;
  Duration _spent = Duration.zero;
  Duration? _since;

  bool get running => _since != null;
  Duration get spent => _spent + (_since == null ? Duration.zero : _now() - _since!);
  Duration get remaining => spent >= duration ? Duration.zero : duration - spent;
  bool get done => remaining == Duration.zero;

  void start() => _since ??= _now();
  void pause() {
    _spent = spent;
    _since = null;
  }
}
