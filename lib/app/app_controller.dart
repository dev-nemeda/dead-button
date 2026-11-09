import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/feedback_service.dart';
import '../progress/level_progress.dart';
import '../settings/app_settings.dart';
import '../storage/app_repository.dart';

final class AppController extends ChangeNotifier {
  AppController(
    this.repository,
    this.feedback, {
    List<String> levelOrder = const ['first_contact'],
  }) : levelOrder = List.unmodifiable(levelOrder) {
    if (levelOrder.isEmpty || levelOrder.toSet().length != levelOrder.length) {
      throw ArgumentError('A nonempty, unique level order is required.');
    }
    final loaded = repository.load();
    _settings = loaded.settings;
    _completed = loaded.completed.where(levelOrder.contains).toSet();
    _unlocked = {
      levelOrder.first,
      ...loaded.unlocked.where(levelOrder.contains),
    };
    for (final id in _completed) {
      _unlocked.add(id);
      final next = levelOrder.indexOf(id) + 1;
      if (next < levelOrder.length) _unlocked.add(levelOrder[next]);
    }
    _currentLevelId = _unlocked.contains(loaded.currentLevelId)
        ? loaded.currentLevelId
        : levelOrder.first;
    _activeRun = loaded.activeRun;
    if (_activeRun != null &&
        (!_unlocked.contains(_activeRun!['levelId']) ||
            _activeRun!['levelId'] != _currentLevelId ||
            !['ready', 'running'].contains(_activeRun!['status']))) {
      _activeRun = null;
    }
    loadNotice = loaded.notice;
    unawaited(feedback.configure(_settings));
  }

  final AppRepository repository;
  final FeedbackService feedback;
  final List<String> levelOrder;
  late AppSettings _settings;
  late Set<String> _completed, _unlocked;
  late String _currentLevelId;
  Map<String, dynamic>? _activeRun;
  String? loadNotice, saveError;
  Future<void> _writes = Future.value();
  bool _disposed = false;
  int _runToken = 0;

  AppSettings get settings => _settings;
  String get currentLevelId => _currentLevelId;

  /// Identifies the screen that owns checkpoints, including same-level replays.
  int get runToken => _runToken;
  Set<String> get unlockedLevelIds => Set.unmodifiable(_unlocked);
  LevelProgress get progress =>
      LevelProgress(Set.unmodifiable(_completed), unlocked: unlockedLevelIds);
  String get recommendedLevelId {
    final resumeId = _activeRun?['levelId'];
    if (resumeId is String && _unlocked.contains(resumeId)) return resumeId;
    if (!_completed.contains(_currentLevelId) &&
        _unlocked.contains(_currentLevelId)) {
      return _currentLevelId;
    }
    return levelOrder.firstWhere(
      (id) => !_completed.contains(id) && _unlocked.contains(id),
      orElse: () => levelOrder.last,
    );
  }

  Map<String, dynamic>? runForLevel(String id) =>
      _activeRun?['levelId'] == id ? _activeRun : null;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> updateSettings(AppSettings settings) {
    _settings = settings;
    unawaited(feedback.configure(settings));
    _notify();
    return _save();
  }

  Future<bool> beginLevel(String id) {
    if (!_unlocked.contains(id) || !levelOrder.contains(id)) {
      throw ArgumentError('Level is locked.');
    }
    _runToken++;
    _currentLevelId = id;
    if (_activeRun?['levelId'] != id) {
      _activeRun = null;
    }
    return _save(forceNotify: true);
  }

  Future<bool> saveRun(Map<String, Object?> snapshot, {int? runToken}) {
    final id = snapshot['levelId'];
    if (_disposed ||
        id is! String ||
        id != _currentLevelId ||
        !_unlocked.contains(id) ||
        (runToken != null && runToken != _runToken)) {
      return Future.value(false);
    }
    final previousRunId = _activeRun?['levelId'];
    _activeRun = ['ready', 'running'].contains(snapshot['status'])
        ? Map<String, dynamic>.from(snapshot)
        : null;
    // No synchronous notify here: this callback also runs during route disposal.
    return _save(forceNotify: previousRunId != _activeRun?['levelId']);
  }

  Future<bool> completeLevel(String id, {int? runToken}) {
    if (_disposed || (runToken != null && runToken != _runToken)) {
      return Future.value(false);
    }
    if (!_unlocked.contains(id)) {
      throw ArgumentError('Cannot complete a locked level.');
    }
    final newlyCompleted = _completed.add(id);
    final clearedRun = _activeRun?['levelId'] == id;
    if (!newlyCompleted && !clearedRun) {
      return _writes.then((_) => saveError == null);
    }
    final next = levelOrder.indexOf(id) + 1;
    if (next < levelOrder.length) _unlocked.add(levelOrder[next]);
    if (clearedRun) _activeRun = null;
    _notify();
    return _save();
  }

  Future<bool> resetProgress() {
    _runToken++;
    _completed.clear();
    _unlocked = {levelOrder.first};
    _currentLevelId = levelOrder.first;
    _activeRun = null;
    _notify();
    return _save();
  }

  Future<bool> retrySave() => _save();

  Future<bool> _save({bool forceNotify = false}) {
    final settings = _settings;
    final completed = {..._completed};
    final unlocked = {..._unlocked};
    final current = _currentLevelId;
    final run = _activeRun;
    final result = Completer<bool>();
    _writes = _writes.then((_) async {
      final previousError = saveError;
      final previousNotice = loadNotice;
      try {
        await repository.save(
          settings,
          completed,
          unlocked: unlocked,
          currentLevelId: current,
          activeRun: run,
        );
        saveError = null;
        loadNotice = null;
        result.complete(true);
      } on FutureStorageVersion {
        saveError =
            'Diese Daten gehören zu einer neueren App-Version. Bitte aktualisiere die App.';
        result.complete(false);
      } on Object {
        saveError =
            'Änderungen sind nur für diese Sitzung gespeichert. Bitte versuche es erneut.';
        result.complete(false);
      }
      if (forceNotify ||
          previousError != saveError ||
          previousNotice != loadNotice) {
        _notify();
      }
    });
    return result.future;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(feedback.dispose());
    super.dispose();
  }
}
