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
    this.notice,
  }) : completed = Set.unmodifiable(completed);

  final AppSettings settings;
  final Set<String> completed;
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
      if (version is int && version > 1) {
        _readOnly = true;
        return AppSnapshot(
          notice:
              'Speicherdaten einer neueren Version erkannt. '
              'Bitte aktualisiere die App; diese Daten bleiben unverändert.',
        );
      }
      if (version != 1) throw const FormatException('Unknown schema');
      return AppSnapshot(
        settings: AppSettings.fromJson(
          json['settings'] as Map<String, dynamic>,
        ),
        completed: (json['completed'] as List<dynamic>).cast<String>().toSet(),
      );
    } on Object {
      return AppSnapshot(
        notice:
            'Lokale Daten konnten nicht gelesen werden. '
            'Die App nutzt vorerst die Standardeinstellungen.',
      );
    }
  }

  Future<void> save(AppSettings settings, Set<String> completed) async {
    if (_readOnly) throw FutureStorageVersion();
    await store.write(
      'snapshot',
      jsonEncode({
        'schemaVersion': 1,
        'settings': settings.toJson(),
        'completed': completed.toList()..sort(),
      }),
    );
  }
}
