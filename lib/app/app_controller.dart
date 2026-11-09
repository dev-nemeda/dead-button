import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/feedback_service.dart';
import '../progress/level_progress.dart';
import '../settings/app_settings.dart';
import '../storage/app_repository.dart';

final class AppController extends ChangeNotifier {
  AppController(this.repository, this.feedback) {
    final loaded = repository.load();
    _settings = loaded.settings;
    _completed = {...loaded.completed};
    loadNotice = loaded.notice;
    unawaited(feedback.configure(_settings));
  }

  final AppRepository repository;
  final FeedbackService feedback;
  late AppSettings _settings;
  late Set<String> _completed;
  String? loadNotice;
  String? saveError;
  Future<void> _writes = Future.value();
  bool _disposed = false;

  AppSettings get settings => _settings;
  LevelProgress get progress => LevelProgress(Set.unmodifiable(_completed));

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> updateSettings(AppSettings settings) {
    _settings = settings;
    unawaited(feedback.configure(settings));
    _notify();
    return _save();
  }

  Future<bool> completeLevel(String id) {
    if (!_completed.add(id)) return _writes.then((_) => saveError == null);
    _notify();
    return _save();
  }

  Future<bool> retrySave() => _save();

  Future<bool> _save() {
    final settings = _settings;
    final completed = {..._completed};
    final result = Completer<bool>();
    _writes = _writes.then((_) async {
      try {
        await repository.save(settings, completed);
        saveError = null;
        loadNotice = null;
        result.complete(true);
      } on FutureStorageVersion {
        saveError =
            'Diese Daten gehören zu einer neueren App-Version. '
            'Bitte aktualisiere die App.';
        result.complete(false);
      } on Object {
        saveError =
            'Änderungen sind nur für diese Sitzung gespeichert. '
            'Bitte versuche es erneut.';
        result.complete(false);
      }
      _notify();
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
