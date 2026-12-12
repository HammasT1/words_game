import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The sound effects; each name matches a file in assets/sounds.
enum GameSound { correct, wrong, win, lose }

/// Plays the game's sound effects.
class GameSounds {
  // Mixes with other apps, so the player's music keeps playing.
  static final _audioContext =
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();

  AudioPlayer? _player;
  bool muted = false;

  Future<void> play(GameSound sound) async {
    if (muted) return;
    try {
      final player = _player ??= AudioPlayer();
      await player.play(AssetSource('sounds/${sound.name}.wav'), ctx: _audioContext);
    } catch (error) {
      // A missing sound must never interrupt the game.
      debugPrint('Could not play ${sound.name}: $error');
    }
  }

  void stop() => _player?.stop().ignore();

  void dispose() => _player?.dispose().ignore();
}
