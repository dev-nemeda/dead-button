import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_controller.dart';
import 'app/dead_button_app.dart';
import 'audio/feedback_service.dart';
import 'audio/local_audio_backend.dart';
import 'levels/level_definition.dart';
import 'storage/app_repository.dart';
import 'storage/preferences_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final level = LevelDefinition.fromJson(
    jsonDecode(await rootBundle.loadString('assets/levels/first_contact.json'))
        as Map<String, dynamic>,
  );
  KeyValueStore store;
  try {
    store = PreferencesStore(await SharedPreferences.getInstance());
  } on Object {
    store = _UnavailableStore();
  }
  final controller = AppController(
    AppRepository(store),
    FeedbackService(LocalAudioBackend()),
  );
  runApp(DeadButtonApp(controller: controller, level: level));
}

/// A storage failure keeps gameplay available and is surfaced by AppRepository.
final class _UnavailableStore implements KeyValueStore {
  @override
  String? read(String key) => throw StateError('Local storage unavailable.');

  @override
  Future<void> write(String key, String value) async {
    throw StateError('Local storage unavailable.');
  }
}
