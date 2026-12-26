enum SprintState { idle, running, paused, completed }

/// A voluntary short reading session. It only advances from active reading time
/// passed to [advance], and only the user can resume it.
class Sprint {
  Sprint();
  SprintState state = SprintState.idle;
  Duration? targetTime;
  int? targetWords;
  Duration elapsed = Duration.zero;
  int words = 0;

  bool get isOpen => state == SprintState.running || state == SprintState.paused;
  Duration get remaining => (targetTime ?? Duration.zero) - elapsed;

  void start({Duration? time, int? words}) {
    assert((time == null) != (words == null));
    targetTime = time;
    targetWords = words;
    elapsed = Duration.zero;
    this.words = 0;
    state = SprintState.running;
  }

  void pause() {
    if (state == SprintState.running) state = SprintState.paused;
  }

  void resume() {
    if (state == SprintState.paused) state = SprintState.running;
  }

  void stop() => state = SprintState.idle;

  /// Returns true once, when the target is reached.
  bool advance({Duration time = Duration.zero, int words = 0}) {
    if (state != SprintState.running) return false;
    elapsed += time;
    this.words += words;
    final t = targetTime;
    if ((t != null && elapsed >= t) || (targetWords != null && this.words >= targetWords!)) {
      if (t != null && elapsed > t) elapsed = t;
      state = SprintState.completed;
      return true;
    }
    return false;
  }

  Map<String, Object?> toJson() => {
    'time': targetTime?.inSeconds,
    'targetWords': targetWords,
    'elapsed': elapsed.inSeconds,
    'words': words,
  };

  /// A sprint recovered after the app was closed always comes back paused.
  static Sprint restore(Map<String, dynamic> j) => Sprint()
    ..targetTime = j['time'] == null ? null : Duration(seconds: j['time'] as int)
    ..targetWords = j['targetWords'] as int?
    ..elapsed = Duration(seconds: j['elapsed'] as int)
    ..words = j['words'] as int
    ..state = SprintState.paused;
}

/// Offers a recall checkpoint every [interval] words, at a sentence end.
class CheckpointScheduler {
  CheckpointScheduler(this.interval);

  /// Zero disables checkpoints.
  int interval;
  int _since = 0;
  bool _open = false;

  bool onRead(int words, {required bool sentenceEnded}) {
    if (interval <= 0) return false;
    _since += words;
    if (_open || _since < interval || !sentenceEnded) return false;
    _open = true;
    return true;
  }

  /// Answered or skipped; the next one waits a full interval.
  void close() {
    _open = false;
    _since = 0;
  }
}
