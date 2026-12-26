import '../../engines/audio_focus.dart';
import '../../engines/sound_player.dart';

/// Optional looping sound for a break. Missing or unplayable audio only sets
/// [failed]; the break goes on in silence.
class Ambience {
  Ambience(this._player, this._focus);
  final SoundPlayer _player;
  final AudioFocus _focus;
  bool playing = false;
  bool failed = false;
  bool _loaded = false;

  Future<void> play(String asset, double volume, void Function() onInterrupted) async {
    try {
      await _focus.acquire(() {
        pause();
        onInterrupted();
      });
      playing = true;
      if (_loaded) {
        await _player.setVolume(volume);
        await _player.resume();
      } else {
        await _player.loopAsset(asset, volume);
        _loaded = true;
      }
    } catch (_) {
      playing = false;
      failed = true;
    }
  }

  Future<void> setVolume(double v) => _player.setVolume(v);

  Future<void> pause() async {
    if (!playing) return;
    playing = false;
    await _player.pause();
  }

  Future<void> dispose() async {
    final wasUsed = _loaded || playing;
    playing = false;
    await _player.dispose();
    if (wasUsed) await _focus.release();
  }
}
