import 'dart:async';

import 'package:audio_session/audio_session.dart';

/// Android audio focus. Playback pauses on calls, other media and unplugged
/// headphones, and never restarts by itself.
abstract class AudioFocus {
  Future<void> acquire(void Function() onInterrupted, {bool speech = false});
  Future<void> release();
}

class SystemAudioFocus implements AudioFocus {
  final _subs = <StreamSubscription<void>>[];

  @override
  Future<void> acquire(void Function() onInterrupted, {bool speech = false}) async {
    await _cancel();
    final session = await AudioSession.instance;
    await session.configure(speech ? const AudioSessionConfiguration.speech() : const AudioSessionConfiguration.music());
    _subs
      ..add(session.interruptionEventStream.where((e) => e.begin).listen((_) => onInterrupted()))
      ..add(session.becomingNoisyEventStream.listen((_) => onInterrupted()));
    await session.setActive(true);
  }

  @override
  Future<void> release() async {
    await _cancel();
    await (await AudioSession.instance).setActive(false);
  }

  Future<void> _cancel() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }
}
