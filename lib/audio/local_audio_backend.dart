import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'feedback_service.dart';

final class LocalAudioBackend implements AudioBackend {
  final AudioPlayer _music = AudioPlayer();
  final AudioPlayer _effects = AudioPlayer();
  bool _musicPlaying = false;
  bool _musicLoaded = false;

  @override
  Future<void> setMusicEnabled(bool enabled) async {
    if (enabled == _musicPlaying) return;
    if (enabled) {
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(0.12);
      if (_musicLoaded) {
        await _music.resume();
      } else {
        await _music.play(AssetSource('audio/ambient.wav'));
        _musicLoaded = true;
      }
    } else {
      await _music.pause();
    }
    _musicPlaying = enabled;
  }

  @override
  Future<void> playEffect(String asset) =>
      _effects.play(AssetSource(asset), volume: 0.35);

  @override
  Future<void> haptic() => HapticFeedback.lightImpact();

  @override
  Future<void> dispose() async {
    await _music.dispose();
    await _effects.dispose();
  }
}
