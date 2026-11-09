import '../settings/app_settings.dart';

enum FeedbackEvent { tool, rewind, reset, success, collision }

abstract interface class AudioBackend {
  Future<void> setMusicEnabled(bool enabled);
  Future<void> playEffect(String asset);
  Future<void> haptic();
  Future<void> dispose();
}

/// Policy is separate from the plugin, so flags and lifecycle are testable.
final class FeedbackService {
  FeedbackService(this.backend);

  final AudioBackend? backend;
  AppSettings _settings = const AppSettings();
  bool _foreground = true;
  Future<void> _queue = Future.value();
  bool _disposed = false;

  Future<void> _run(Future<void> Function() operation) {
    _queue = _queue.then((_) async {
      if (_disposed) return;
      try {
        await operation();
      } on Exception {
        // An unavailable audio device must never stop an offline game.
      }
    });
    return _queue;
  }

  Future<void> configure(AppSettings settings) {
    _settings = settings;
    return _run(() async {
      await backend?.setMusicEnabled(_settings.music && _foreground);
    });
  }

  Future<void> setForeground(bool foreground) {
    _foreground = foreground;
    return configure(_settings);
  }

  Future<void> emit(FeedbackEvent event) => _run(() async {
    if (!_foreground) return;
    if (_settings.soundEffects) {
      await backend?.playEffect(
        'audio/${switch (event) {
          FeedbackEvent.tool => 'tool',
          FeedbackEvent.rewind => 'rewind',
          FeedbackEvent.reset => 'reset',
          FeedbackEvent.success => 'success',
          FeedbackEvent.collision => 'collision',
        }}.wav',
      );
    }
    if (_settings.haptics) await backend?.haptic();
  });

  Future<void> dispose() async {
    await _queue;
    _disposed = true;
    await backend?.dispose();
  }
}
