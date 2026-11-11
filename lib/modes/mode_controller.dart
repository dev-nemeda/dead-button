import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../generation/generated_level.dart';
import 'generation_service.dart';
import 'mode_models.dart';
import 'mode_repository.dart';

export 'mode_models.dart'
    show GeneratedMode, GeneratedRun, InfiniteSummary, DailySummary;

final class ModeController extends ChangeNotifier {
  ModeController({
    required this.repository,
    required this.service,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final ModeRepository repository;
  final GenerationService service;
  final DateTime Function() _now;
  ModeState _state = ModeState();
  ModeState? _lastSavedState;
  bool _initialized = false, _busy = false, _disposed = false;
  bool _resetRequested = false;
  String? _error, _notice, _saveError, _fallbackNotice;
  Future<void>? _initializing;
  Future<void> _writes = Future.value();
  int _operation = 0, _token = 0;
  GeneratedRun? _activeRun;
  final _challengeCache = <String, GeneratedLevel>{};
  final _pendingChallenges = <String, GeneratedLevel>{};
  final _snapshots = <String, Map<String, dynamic>?>{};
  final _pendingSnapshots = <String, Map<String, dynamic>?>{};

  bool get initialized => _initialized;
  bool get busy => _busy;
  bool get isReadOnly => repository.readOnly;
  String? get error => _error;
  String? get notice => _notice;
  String? get saveError => _saveError;
  int get infiniteUnlocked => _state.infiniteUnlocked;
  Set<int> get infiniteCompleted => Set.unmodifiable(
    _state.infinite.values
        .where((entry) => entry.completed)
        .map((entry) => entry.index!),
  );
  List<InfiniteSummary> get infiniteHistory => List.unmodifiable(
    (_state.infinite.values.toList()
          ..sort((a, b) => b.index!.compareTo(a.index!)))
        .map(
          (entry) => InfiniteSummary(
            index: entry.index!,
            seed: entry.seed,
            generatorVersion: entry.generatorVersion,
            difficulty: entry.difficulty,
            completed: entry.completed,
          ),
        ),
  );
  DailySummary get daily {
    final date = utcDateKey(_now());
    final entry = _state.daily[date];
    return DailySummary(
      date: date,
      completed: entry?.completed ?? false,
      attempts: entry?.attempts ?? 0,
    );
  }

  Duration get untilNextDaily {
    final now = _now().toUtc();
    return DateTime.utc(now.year, now.month, now.day + 1).difference(now);
  }

  Future<void> initialize() async {
    if (_initialized || _disposed) return;
    if (_initializing != null) return _initializing;
    final loading = _initialize();
    _initializing = loading;
    try {
      await loading;
    } finally {
      _initializing = null;
    }
  }

  Future<void> _initialize() async {
    _busy = true;
    _error = null;
    _notify();
    try {
      final loaded = await repository.load();
      if (_disposed) return;
      _state = loaded;
      if (loaded.notice == null) _lastSavedState = loaded;
      _notice = loaded.notice;
      _initialized = true;
    } on Object {
      _error = 'Modi konnten nicht geladen werden. Bitte versuche es erneut.';
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<GeneratedRun?> openInfinite([int? index]) =>
      _open(GeneratedMode.infinite, index: index);

  Future<GeneratedRun?> openDaily([String? date]) =>
      _open(GeneratedMode.daily, date: date);

  Future<GeneratedRun?> _open(
    GeneratedMode mode, {
    int? index,
    String? date,
  }) async {
    final followsToday = mode == GeneratedMode.daily && date == null;
    await initialize();
    if (!_initialized || _disposed) return null;
    if (mode == GeneratedMode.infinite) index ??= infiniteUnlocked;
    if (mode == GeneratedMode.daily) date ??= utcDateKey(_now());
    if (repository.readOnly) {
      _error = 'Bitte aktualisiere die App, um diese Modusdaten zu öffnen.';
      _notify();
      return null;
    }
    final operation = ++_operation;
    final openedDay = utcDateKey(_now());
    bool stillCurrent() {
      if (!_isCurrent(operation)) return false;
      if (followsToday && openedDay != utcDateKey(_now())) {
        _error = 'Der UTC-Tag hat gewechselt. Öffne die Tagesaufgabe erneut.';
        return false;
      }
      return true;
    }

    _resetRequested = false;
    final token = ++_token;
    _activeRun = null;
    _busy = true;
    _error = null;
    _notify();
    try {
      if (mode == GeneratedMode.infinite &&
          (index == null || index < 1 || index > infiniteUnlocked)) {
        throw ArgumentError('Infinite level is locked.');
      }
      if (mode == GeneratedMode.daily) parseUtcDate(date!);
      var entry = mode == GeneratedMode.infinite
          ? _state.infinite[index]
          : _state.daily[date];
      String? fallbackReason;
      GeneratedLevel challenge;
      if (entry != null) {
        challenge =
            _pendingChallenges[entry.recordId] ??
            _challengeCache[entry.recordId] ??
            await repository.loadChallenge(entry);
        if (!stillCurrent()) return null;
        _remember(_challengeCache, entry.recordId, challenge, 8);
      } else {
        final outcome = mode == GeneratedMode.infinite
            ? await service.infinite(
                index: index!,
                recent: _recentFingerprints(),
                recentFallbackAssets: _recentFallbacks(),
              )
            : await service.daily(parseUtcDate(date!));
        if (!stillCurrent()) return null;
        challenge = outcome.challenge;
        fallbackReason = outcome.fallbackReason;
        final recordId = repository.recordIdFor(challenge);
        entry = ModeEntry(
          mode: mode,
          recordId: recordId,
          seed: challenge.seed,
          generatorVersion: challenge.generatorVersion,
          difficulty: challenge.difficulty,
          index: index,
          date: date,
          dateSeed: outcome.dateSeed,
          source: outcome.source.name,
          assetPath: outcome.assetPath,
        );
        _pendingChallenges[recordId] = challenge;
        _remember(_challengeCache, recordId, challenge, 8);
        _replaceEntry(entry);
        if (mode == GeneratedMode.infinite) {
          _state = ModeState(
            infiniteUnlocked: _state.infiniteUnlocked,
            infinite: _state.infinite,
            daily: _state.daily,
            recent: [..._state.recent, challenge.fingerprint],
          );
        }
        // A reset/new record never resurrects a checkpoint from an old index.
        _remember(_snapshots, entry.key, null, 9);
        _pendingSnapshots[entry.key] = null;
      }
      if (entry.source == GenerationSource.fallback.name) {
        _fallbackNotice =
            fallbackReason?.contains('fallbackPoolReused') ?? false
            ? 'Eine bereits verwendete geprüfte Aufgabe wird erneut gespielt. Der Offline-Vorrat ist begrenzt.'
            : 'Eine mitgelieferte, geprüfte Aufgabe wird verwendet. Seed und Generatorversion sind gespeichert.';
        _notice = _fallbackNotice;
      } else if (_notice == _fallbackNotice) {
        _notice = null;
        _fallbackNotice = null;
      }
      if (_pendingSnapshots.containsKey(entry.key)) {
        _remember(_snapshots, entry.key, _pendingSnapshots[entry.key], 9);
      } else if (!_snapshots.containsKey(entry.key)) {
        try {
          final snapshot = await repository.loadSnapshot(entry.key);
          if (!stillCurrent()) return null;
          if (snapshot != null && !_compatibleSnapshot(snapshot, challenge)) {
            _notice =
                'Der gespeicherte Lauf ist nicht kompatibel. Die Aufgabe und der Fortschritt bleiben erhalten.';
            _remember(_snapshots, entry.key, null, 9);
            _pendingSnapshots[entry.key] = null;
          } else {
            _remember(_snapshots, entry.key, snapshot, 9);
          }
        } on FormatException {
          if (!stillCurrent()) return null;
          _notice =
              'Der gespeicherte Lauf konnte nicht gelesen werden. Die Aufgabe und der Fortschritt bleiben erhalten.';
          _remember(_snapshots, entry.key, null, 9);
          _pendingSnapshots[entry.key] = null;
        }
      }
      if (!stillCurrent()) return null;
      _remember(_snapshots, entry.key, _snapshots[entry.key], 9);
      final run = GeneratedRun(
        challenge: challenge,
        mode: mode,
        index: index,
        date: date,
        token: token,
      );
      _activeRun = run;
      await _save();
      if (!stillCurrent()) return null;
      return run;
    } on FutureModeStorageVersion {
      if (_isCurrent(operation)) {
        _notice =
            'Modusdaten einer neueren App-Version bleiben unverändert. Bitte aktualisiere die App.';
        _error = 'Diese Aufgabe benötigt eine neuere App-Version.';
      }
      return null;
    } on ArgumentError {
      if (_isCurrent(operation)) {
        _error = 'Diese Infinite-Aufgabe ist noch gesperrt.';
      }
      return null;
    } on Object {
      if (_isCurrent(operation)) {
        _error =
            'Die Aufgabe konnte nicht geladen werden. Bitte versuche es erneut.';
      }
      return null;
    } finally {
      if (_isCurrent(operation)) {
        _busy = false;
        _notify();
      }
    }
  }

  Map<String, dynamic>? snapshotFor(GeneratedRun run) {
    if (!_valid(run)) return null;
    final snapshot = _snapshots[run.key];
    return snapshot == null ? null : _copySnapshot(snapshot);
  }

  void saveRun(GeneratedRun run, Map<String, Object?> snapshot) {
    if (!_valid(run) || snapshot['levelId'] != run.challenge.level.id) return;
    final active = ['ready', 'running'].contains(snapshot['status'])
        ? _copySnapshot(snapshot)
        : null;
    _remember(_snapshots, run.key, active, 9);
    _pendingSnapshots[run.key] = active;
    // GameScreen also checkpoints while disposing; notify only asynchronously.
    unawaited(_save());
  }

  void recordAttempt(GeneratedRun run) {
    if (!_valid(run)) return;
    final entry = _entryFor(run);
    if (entry == null) return;
    _replaceEntry(entry.copyWith(attempts: entry.attempts + 1));
    _notify();
    unawaited(_save());
  }

  Future<void> complete(GeneratedRun run) async {
    if (!_valid(run)) return;
    final entry = _entryFor(run);
    if (entry == null) return;
    _replaceEntry(entry.copyWith(completed: true));
    if (run.mode == GeneratedMode.infinite) {
      var unlocked = _state.infiniteUnlocked;
      while (_state.infinite[unlocked]?.completed ?? false) {
        unlocked++;
      }
      _state = ModeState(
        infiniteUnlocked: unlocked,
        infinite: _state.infinite,
        daily: _state.daily,
        recent: _state.recent,
      );
    }
    _remember(_snapshots, run.key, null, 9);
    _pendingSnapshots[run.key] = null;
    _notify();
    await _save();
  }

  Future<GeneratedRun?> next(GeneratedRun run) async {
    if (!_valid(run) ||
        run.mode != GeneratedMode.infinite ||
        !(_entryFor(run)?.completed ?? false)) {
      return null;
    }
    return openInfinite(run.index! + 1);
  }

  Future<void> resetProgress() async {
    await initialize();
    if (!_initialized || _disposed) return;
    if (repository.readOnly) {
      _saveError =
          'Diese Modusdaten gehören zu einer neueren App-Version und bleiben unverändert.';
      _notify();
      return;
    }
    final operation = ++_operation;
    _token++;
    _activeRun = null;
    _busy = true;
    _resetRequested = true;
    _notify();
    try {
      await _writes;
      if (!_isCurrent(operation)) return;
      await repository.ensureSnapshotsWritable(
        [
          ..._state.infinite.values,
          ..._state.daily.values,
        ].map((entry) => entry.key),
      );
      if (!_isCurrent(operation)) return;
    } on FutureModeStorageVersion {
      _saveError =
          'Diese Modusdaten gehören zu einer neueren App-Version und bleiben unverändert.';
      _busy = false;
      _notify();
      return;
    } on Object {
      _saveError =
          'Der Modusfortschritt konnte nicht zurückgesetzt werden. Bitte versuche es erneut.';
      _busy = false;
      _notify();
      return;
    }
    _busy = false;
    _resetRequested = false;
    for (final entry in [..._state.infinite.values, ..._state.daily.values]) {
      _pendingSnapshots[entry.key] = null;
    }
    _snapshots.clear();
    _challengeCache.clear();
    _pendingChallenges.clear();
    _state = ModeState();
    _error = null;
    _notice = null;
    _fallbackNotice = null;
    _notify();
    await _save();
  }

  Future<void> retrySave() => _resetRequested ? resetProgress() : _save();

  ModeEntry? _entryFor(GeneratedRun run) => run.mode == GeneratedMode.infinite
      ? _state.infinite[run.index]
      : _state.daily[run.date];

  bool _valid(GeneratedRun run) =>
      !_disposed &&
      !repository.readOnly &&
      identical(run, _activeRun) &&
      run.token == _token;

  bool _isCurrent(int operation) => !_disposed && operation == _operation;

  bool _compatibleSnapshot(
    Map<String, dynamic> snapshot,
    GeneratedLevel challenge,
  ) =>
      snapshot['levelId'] == challenge.level.id &&
      ['ready', 'running'].contains(snapshot['status']);

  Map<String, dynamic> _copySnapshot(Map<String, Object?> snapshot) =>
      jsonDecode(jsonEncode(snapshot)) as Map<String, dynamic>;

  void _replaceEntry(ModeEntry entry) {
    _state = ModeState(
      infiniteUnlocked: _state.infiniteUnlocked,
      infinite: entry.mode == GeneratedMode.infinite
          ? {..._state.infinite, entry.index!: entry}
          : _state.infinite,
      daily: entry.mode == GeneratedMode.daily
          ? {..._state.daily, entry.date!: entry}
          : _state.daily,
      recent: _state.recent,
    );
  }

  List<Map<String, dynamic>> _recentFingerprints() => _state.recent;

  List<String> _recentFallbacks() => _state.infinite.values
      .map((entry) => entry.assetPath)
      .whereType<String>()
      .toList();

  /// Pending writes own unsaved values independently of these small LRU caches.
  void _remember<K, V>(Map<K, V> cache, K key, V value, int limit) {
    cache.remove(key);
    cache[key] = value;
    if (cache.length > limit) cache.remove(cache.keys.first);
  }

  Future<void> _save() {
    if (!_initialized || _disposed) return Future.value();
    final state = _state;
    final challenges = {..._pendingChallenges};
    final snapshots = {..._pendingSnapshots};
    final finished = Completer<void>();
    _writes = _writes.then((_) async {
      try {
        if (repository.readOnly) throw FutureModeStorageVersion();
        // A committed index always references complete durable challenge records.
        for (final entry in challenges.entries) {
          await repository.writeChallenge(entry.key, entry.value);
        }
        for (final entry in snapshots.entries) {
          await repository.writeSnapshot(entry.key, entry.value);
        }
        // Checkpoints keep the same immutable metadata object. Only metadata
        // changes require rewriting the index; failed writes remain retryable.
        if (!identical(state, _lastSavedState)) {
          await repository.save(state);
          _lastSavedState = state;
        }
        for (final entry in challenges.entries) {
          if (identical(_pendingChallenges[entry.key], entry.value)) {
            _pendingChallenges.remove(entry.key);
          }
        }
        for (final entry in snapshots.entries) {
          if (identical(_pendingSnapshots[entry.key], entry.value)) {
            _pendingSnapshots.remove(entry.key);
          }
        }
        final changed = _saveError != null;
        _saveError = null;
        if (changed) _notify();
      } on FutureModeStorageVersion {
        _saveError =
            'Diese Modusdaten gehören zu einer neueren App-Version. Bitte aktualisiere die App.';
        _notify();
      } on Object {
        _saveError =
            'Modusänderungen sind nur für diese Sitzung gespeichert. Bitte versuche es erneut.';
        _notify();
      } finally {
        finished.complete();
      }
    });
    return finished.future;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _operation++;
    _token++;
    super.dispose();
  }
}
