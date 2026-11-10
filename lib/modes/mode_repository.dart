import 'dart:convert';

import '../generation/generated_level.dart';
import 'mode_models.dart';
import 'mode_store.dart';

final class FutureModeStorageVersion implements Exception {}

/// Index metadata contains no challenge definition, solution or simulation state.
final class ModeEntry {
  const ModeEntry({
    required this.mode,
    required this.recordId,
    required this.seed,
    required this.generatorVersion,
    required this.difficulty,
    this.index,
    this.date,
    this.dateSeed,
    this.completed = false,
    this.attempts = 0,
    required this.source,
    this.assetPath,
  });

  factory ModeEntry.fromJson(Map<String, dynamic> json, GeneratedMode mode) {
    final entry = ModeEntry(
      mode: mode,
      recordId: json['recordId'] as String,
      seed: json['seed'] as int,
      generatorVersion: json['generatorVersion'] as String,
      difficulty: Difficulty.values.byName(json['difficulty'] as String),
      index: json['index'] as int?,
      date: json['date'] as String?,
      dateSeed: json['dateSeed'] as int?,
      completed: json['completed'] as bool,
      attempts: json['attempts'] as int,
      source: json['source'] as String,
      assetPath: json['assetPath'] as String?,
    );
    if (entry.recordId.isEmpty ||
        entry.generatorVersion.isEmpty ||
        entry.attempts < 0 ||
        (mode == GeneratedMode.infinite &&
            (entry.index == null || entry.index! < 1)) ||
        (mode == GeneratedMode.daily &&
            (entry.date == null || entry.dateSeed == null))) {
      throw const FormatException('Malformed mode metadata.');
    }
    if (entry.date != null) parseUtcDate(entry.date!);
    return entry;
  }

  final GeneratedMode mode;
  final String recordId, generatorVersion, source;
  final int seed;
  final Difficulty difficulty;
  final int? index, dateSeed;
  final String? date, assetPath;
  final bool completed;
  final int attempts;

  String get key =>
      mode == GeneratedMode.infinite ? 'infinite:$index' : 'daily:$date';

  ModeEntry copyWith({bool? completed, int? attempts}) => ModeEntry(
    mode: mode,
    recordId: recordId,
    seed: seed,
    generatorVersion: generatorVersion,
    difficulty: difficulty,
    index: index,
    date: date,
    dateSeed: dateSeed,
    completed: completed ?? this.completed,
    attempts: attempts ?? this.attempts,
    source: source,
    assetPath: assetPath,
  );

  Map<String, dynamic> toJson() => {
    'recordId': recordId,
    'seed': seed,
    'generatorVersion': generatorVersion,
    'difficulty': difficulty.name,
    'completed': completed,
    'attempts': attempts,
    'source': source,
    if (index != null) 'index': index,
    if (date != null) 'date': date,
    if (dateSeed != null) 'dateSeed': dateSeed,
    if (assetPath != null) 'assetPath': assetPath,
  };
}

final class ModeState {
  ModeState({
    this.infiniteUnlocked = 1,
    Map<int, ModeEntry> infinite = const {},
    Map<String, ModeEntry> daily = const {},
    List<Map<String, dynamic>> recent = const [],
    this.notice,
  }) : infinite = Map.unmodifiable(infinite),
       daily = Map.unmodifiable(daily),
       recent = List.unmodifiable(recent.reversed.take(12).toList().reversed);

  factory ModeState.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported mode schema.');
    }
    final infinite = <int, ModeEntry>{};
    final daily = <String, ModeEntry>{};
    for (final raw in json['infinite'] as List<dynamic>) {
      final entry = ModeEntry.fromJson(
        raw as Map<String, dynamic>,
        GeneratedMode.infinite,
      );
      if (infinite.containsKey(entry.index)) {
        throw const FormatException('Duplicate index.');
      }
      infinite[entry.index!] = entry;
    }
    for (final raw in json['daily'] as List<dynamic>) {
      final entry = ModeEntry.fromJson(
        raw as Map<String, dynamic>,
        GeneratedMode.daily,
      );
      if (daily.containsKey(entry.date)) {
        throw const FormatException('Duplicate date.');
      }
      daily[entry.date!] = entry;
    }
    final storedUnlocked = json['infiniteUnlocked'] as int;
    if (storedUnlocked < 1) {
      throw const FormatException('Invalid unlock index.');
    }
    // Unlocking requires every preceding index, including after interrupted writes.
    var unlocked = 1;
    while (infinite[unlocked]?.completed ?? false) {
      unlocked++;
    }
    if (infinite.keys.any((index) => index > unlocked)) {
      throw const FormatException('Locked metadata.');
    }
    return ModeState(
      infiniteUnlocked: unlocked,
      infinite: infinite,
      daily: daily,
      recent: (json['recent'] as List<dynamic>? ?? const [])
          .map((raw) => Map<String, dynamic>.from(raw as Map))
          .toList(),
    );
  }

  final int infiniteUnlocked;
  final Map<int, ModeEntry> infinite;
  final Map<String, ModeEntry> daily;
  final List<Map<String, dynamic>> recent;
  final String? notice;

  Map<String, dynamic> toJson() => {
    'schemaVersion': 1,
    'infiniteUnlocked': infiniteUnlocked,
    'infinite':
        (infinite.values.toList()..sort((a, b) => a.index!.compareTo(b.index!)))
            .map((entry) => entry.toJson())
            .toList(),
    'daily': (daily.values.toList()..sort((a, b) => a.date!.compareTo(b.date!)))
        .map((entry) => entry.toJson())
        .toList(),
    'recent': recent,
  };
}

final class ModeRepository {
  ModeRepository(this.store);

  static const indexKey = 'dead_button.modes.index';
  static const _recordPrefix = 'dead_button.modes.record.';
  static const _snapshotPrefix = 'dead_button.modes.run.';
  final ModeStore store;
  bool _readOnly = false;
  bool get readOnly => _readOnly;

  Future<ModeState> load() async {
    final raw = await store.read(indexKey);
    if (raw == null) return ModeState();
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (json['schemaVersion'] is int && (json['schemaVersion'] as int) > 1) {
        _readOnly = true;
        return ModeState(
          notice:
              'Modusdaten einer neueren App-Version erkannt. Bitte aktualisiere die App; die Daten bleiben unverändert.',
        );
      }
      return ModeState.fromJson(json);
    } on Object {
      return ModeState(
        notice:
            'Modusdaten konnten nicht gelesen werden. Story und Einstellungen bleiben erhalten.',
      );
    }
  }

  Future<void> save(ModeState state) async {
    _checkWritable();
    await store.write(indexKey, jsonEncode(state.toJson()));
  }

  String recordIdFor(GeneratedLevel challenge) {
    // Content address makes records immutable and harmless to reuse after reset.
    final bytes = utf8.encode(jsonEncode(challenge.toJson()));
    var hash = 0x811c9dc5;
    var second = 0x9e3779b9;
    for (final byte in bytes) {
      hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
      second = ((second ^ byte) * 0x85ebca6b) & 0xffffffff;
    }
    return '${challenge.generatorVersion}_${hash.toRadixString(16).padLeft(8, '0')}${second.toRadixString(16).padLeft(8, '0')}';
  }

  Future<void> writeChallenge(String recordId, GeneratedLevel challenge) async {
    _checkWritable();
    if (recordIdFor(challenge) != recordId) {
      throw ArgumentError('Record identity mismatch.');
    }
    final raw = jsonEncode(challenge.toJson());
    final key = _recordKey(recordId);
    final existing = await store.read(key);
    if (existing == raw) return;
    if (existing != null) {
      _checkRecordVersion(existing);
      throw StateError('Immutable challenge record already exists.');
    }
    await store.write(key, raw);
  }

  Future<GeneratedLevel> loadChallenge(ModeEntry entry) async {
    final raw = await store.read(_recordKey(entry.recordId));
    if (raw == null) throw const FormatException('Missing challenge record.');
    _checkRecordVersion(raw);
    final challenge = GeneratedLevel.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
    if (challenge.seed != entry.seed ||
        challenge.generatorVersion != entry.generatorVersion ||
        challenge.difficulty != entry.difficulty ||
        recordIdFor(challenge) != entry.recordId) {
      throw const FormatException('Challenge metadata mismatch.');
    }
    return challenge;
  }

  Future<Map<String, dynamic>?> loadSnapshot(String key) async {
    final raw = await store.read(_snapshotKey(key));
    if (raw == null) return null;
    final json = jsonDecode(raw) as Map<String, dynamic>;
    if (json['schemaVersion'] is int && (json['schemaVersion'] as int) > 1) {
      _readOnly = true;
      throw FutureModeStorageVersion();
    }
    if (json['schemaVersion'] != 1 ||
        json['snapshot'] is! Map<String, dynamic>) {
      throw const FormatException('Malformed mode snapshot.');
    }
    return json['snapshot'] as Map<String, dynamic>;
  }

  Future<void> writeSnapshot(String key, Map<String, dynamic>? snapshot) async {
    _checkWritable();
    await ensureSnapshotsWritable([key]);
    if (snapshot == null) {
      await store.remove(_snapshotKey(key));
    } else {
      await store.write(
        _snapshotKey(key),
        jsonEncode({'schemaVersion': 1, 'snapshot': snapshot}),
      );
    }
  }

  /// Reset checks every affected checkpoint before deleting any of them. This
  /// discovers a future checkpoint without eagerly loading levels during lists.
  Future<void> ensureSnapshotsWritable(Iterable<String> keys) async {
    _checkWritable();
    for (final key in keys) {
      final raw = await store.read(_snapshotKey(key));
      if (raw == null) continue;
      try {
        _checkRecordVersion(raw);
      } on FormatException {
        // Corrupt current/legacy snapshots may be replaced; future ones may not.
      } on TypeError {
        // A non-object payload is corrupt, not a recognized future schema.
      }
    }
  }

  String _recordKey(String id) {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(id)) {
      throw const FormatException('Invalid record identity.');
    }
    return '$_recordPrefix$id';
  }

  String _snapshotKey(String key) {
    if (!RegExp(
      r'^(infinite:[1-9]\d*|daily:\d{4}-\d{2}-\d{2})$',
    ).hasMatch(key)) {
      throw const FormatException('Invalid run identity.');
    }
    return '$_snapshotPrefix$key';
  }

  void _checkRecordVersion(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    if (json['schemaVersion'] is int && (json['schemaVersion'] as int) > 1) {
      _readOnly = true;
      throw FutureModeStorageVersion();
    }
  }

  void _checkWritable() {
    if (_readOnly) throw FutureModeStorageVersion();
  }
}
