import 'package:dead_button/app/app_controller.dart';
import 'package:dead_button/audio/feedback_service.dart';
import 'package:dead_button/settings/app_settings.dart';
import 'package:dead_button/storage/app_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';

final class RecordingAudio implements AudioBackend {
  bool music = false;
  final effects = <String>[];
  int haptics = 0;

  @override
  Future<void> setMusicEnabled(bool enabled) async => music = enabled;
  @override
  Future<void> playEffect(String asset) async => effects.add(asset);
  @override
  Future<void> haptic() async => haptics++;
  @override
  Future<void> dispose() async {}
}

void main() {
  test('rapid updates persist in order and completion is idempotent', () async {
    final store = MemoryStore();
    final controller = AppController(
      AppRepository(store),
      FeedbackService(null),
    );
    final first = controller.updateSettings(
      controller.settings.copyWith(theme: AppThemeMode.dark),
    );
    final second = controller.updateSettings(
      controller.settings.copyWith(
        theme: AppThemeMode.light,
        reduceMotion: true,
      ),
    );
    await Future.wait([first, second]);
    await controller.completeLevel('first_contact');
    await controller.completeLevel('first_contact');
    final saved = AppRepository(store).load();
    expect(saved.settings.theme, AppThemeMode.light);
    expect(saved.settings.reduceMotion, isTrue);
    expect(saved.completed, {'first_contact'});
    controller.dispose();
  });

  test('failed writes remain visible and can actually be retried', () async {
    final store = MemoryStore()..failWrites = true;
    final controller = AppController(
      AppRepository(store),
      FeedbackService(null),
    );
    expect(
      await controller.updateSettings(
        controller.settings.copyWith(music: false),
      ),
      isFalse,
    );
    expect(controller.saveError, isNotNull);
    store.failWrites = false;
    expect(await controller.retrySave(), isTrue);
    expect(controller.saveError, isNull);
    expect(AppRepository(store).load().settings.music, isFalse);
    controller.dispose();
  });

  test(
    'music, effects and haptics respect separate toggles and lifecycle',
    () async {
      final backend = RecordingAudio();
      final feedback = FeedbackService(backend);
      await feedback.configure(const AppSettings(soundEffects: false));
      await feedback.emit(FeedbackEvent.success);
      expect(backend.music, isTrue);
      expect(backend.effects, isEmpty);
      expect(backend.haptics, 1);
      await feedback.configure(const AppSettings(music: false, haptics: false));
      await feedback.emit(FeedbackEvent.collision);
      expect(backend.music, isFalse);
      expect(backend.effects, ['audio/collision.wav']);
      expect(backend.haptics, 1);
      await feedback.configure(const AppSettings());
      await feedback.setForeground(false);
      await feedback.emit(FeedbackEvent.success);
      expect(backend.music, isFalse);
      expect(backend.effects, hasLength(1));
      await feedback.setForeground(true);
      expect(backend.music, isTrue);
      await feedback.dispose();
    },
  );
}
