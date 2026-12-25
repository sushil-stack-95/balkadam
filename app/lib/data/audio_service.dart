import 'package:audioplayers/audioplayers.dart';

/// Lightweight offline audio SFX player (Sargam notes, bubble pop, chimes).
/// Respects parent's 1-tap mute toggle (fixes the #1 repetitive-audio complaint on Play Store!).
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final AudioPlayer _player = AudioPlayer();
  bool muted = false;

  Future<void> playAsset(String assetPath) async {
    if (muted) return;
    try {
      await _player.stop();
      await _player.play(AssetSource(assetPath));
    } catch (_) {
      // Silently ignore on headless CI / unsupported test hosts
    }
  }

  Future<void> playSargamNote(String noteKey) => playAsset('audio/$noteKey.wav');
  Future<void> playBubblePop() => playAsset('audio/bubble_pop.wav');
  Future<void> playStarChime() => playAsset('audio/chime_star.wav');
  Future<void> playShabash() => playAsset('audio/shabash.wav');
}
