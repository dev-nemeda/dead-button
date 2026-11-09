import 'dart:convert';

import 'package:dead_button/settings/app_settings.dart';
import 'package:dead_button/storage/app_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';

void main() {
  test(
    'all settings and completion survive a new repository instance',
    () async {
      final store = MemoryStore();
      final repository = AppRepository(store)..load();
      const settings = AppSettings(
        theme: AppThemeMode.light,
        music: false,
        soundEffects: false,
        haptics: false,
        reduceMotion: true,
      );
      await repository.save(settings, {'first_contact'});
      final reloaded = AppRepository(store).load();
      expect(reloaded.settings.toJson(), settings.toJson());
      expect(reloaded.completed, {'first_contact'});
    },
  );

  test('corrupt local data falls back safely with a visible notice', () {
    final snapshot = AppRepository(MemoryStore({'snapshot': '{broken'})).load();
    expect(snapshot.settings.theme, AppThemeMode.system);
    expect(snapshot.completed, isEmpty);
    expect(snapshot.notice, isNotNull);
  });

  test(
    'future data is preserved instead of overwritten by an old app',
    () async {
      final original = jsonEncode({'schemaVersion': 99, 'futureData': true});
      final store = MemoryStore({'snapshot': original});
      final repository = AppRepository(store);
      expect(repository.load().notice, contains('neueren'));
      await expectLater(
        repository.save(const AppSettings(), {'first_contact'}),
        throwsA(isA<FutureStorageVersion>()),
      );
      expect(store.read('snapshot'), original);
    },
  );
}
