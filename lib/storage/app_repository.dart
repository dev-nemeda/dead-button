import 'dart:convert';

import '../settings/app_settings.dart';

abstract interface class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
}

final class FutureStorageVersion implements Exception {}

final class AppSnapshot {
  AppSnapshot({
    this.settings = const AppSettings(),
    Set<String> completed = const {},
    Set<String> unlocked = const {'first_contact'},
    this.currentLevelId = 'first_contact',
    this.activeRun,
    this.notice,
  }) : completed = Set.unmodifiable(completed),
       unlocked = Set.unmodifiable(unlocked);
  final AppSettings settings;
  final Set<String> completed, unlocked;
  final String currentLevelId;
  final Map<String, dynamic>? activeRun;
  final String? notice;
}

final class AppRepository {
  AppRepository(this.store);
  final KeyValueStore store;
  bool _readOnly = false;

  AppSnapshot load() {
    try {
      final raw = store.read('snapshot');
      if (raw == null) return AppSnapshot();
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final version = json['schemaVersion'];
      if (version is int && version > 2) {
        _readOnly = true;
        return AppSnapshot(
          notice:
              'Speicherdaten einer neueren Version erkannt. '
              'Bitte aktualisiere die App; diese Daten bleiben unverändert.',
        );
      }
      if (version != 1 && version != 2) {
        throw const FormatException('Unknown schema');
      }
      final completed = (json['completed'] as List<dynamic>)
          .cast<String>()
          .toSet();
      final run = json['activeRun'];
      return AppSnapshot(
        settings: AppSettings.fromJson(
          json['settings'] as Map<String, dynamic>,
        ),
        completed: completed,
        unlocked: version == 1
            ? {'first_contact'}
            : (json['unlocked'] as List<dynamic>).cast<String>().toSet(),
        currentLevelId: json['currentLevelId'] as String? ?? 'first_contact',
        activeRun: run is Map<String, dynamic> ? run : null,
        notice: run != null && run is! Map<String, dynamic>
            ? 'Der letzte Lauf konnte nicht gelesen werden. Fortschritt und Einstellungen bleiben erhalten.'
            : null,
      );
    } on Object {
      return AppSnapshot(
        notice:
            'Lokale Daten konnten nicht gelesen werden. '
            'Die App nutzt vorerst die Standardeinstellungen.',
      );
    }
  }

  Future<void> save(
    AppSettings settings,
    Set<String> completed, {
    Set<String> unlocked = const {'first_contact'},
    String currentLevelId = 'first_contact',
    Map<String, dynamic>? activeRun,
  }) async {
    if (_readOnly) throw FutureStorageVersion();
    await store.write(
      'snapshot',
      jsonEncode({
        'schemaVersion': 2,
        'settings': settings.toJson(),
        'completed': completed.toList()..sort(),
        'unlocked': unlocked.toList()..sort(),
        'currentLevelId': currentLevelId,
        'activeRun': activeRun,
      }),
    );
  }
}
