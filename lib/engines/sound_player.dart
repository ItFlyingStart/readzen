import 'package:just_audio/just_audio.dart';

/// Plays bundled ambience and the user's own recordings.
abstract class SoundPlayer {
  Future<void> loopAsset(String asset, double volume);

  /// Completes when the file ends or playback is stopped.
  Future<void> playFile(String path);
  Future<void> setVolume(double volume);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> dispose();
}

class DeviceSoundPlayer implements SoundPlayer {
  // Interruptions are handled by AudioFocus, which never resumes by itself.
  final _player = AudioPlayer(handleInterruptions: false);

  @override
  Future<void> loopAsset(String asset, double volume) async {
    await _player.setVolume(volume);
    await _player.setAsset(asset);
    await _player.setLoopMode(LoopMode.one);
    _start();
  }

  void _start() => _player.play().ignore();

  @override
  Future<void> playFile(String path) async {
    await _player.setLoopMode(LoopMode.off);
    await _player.setVolume(1);
    await _player.setFilePath(path);
    await _player.play();
    await _player.stop();
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> resume() async => _start();
  @override
  Future<void> stop() => _player.stop();
  @override
  Future<void> dispose() => _player.dispose();
}
