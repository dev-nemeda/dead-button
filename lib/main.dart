import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_controller.dart';
import 'app/dead_button_app.dart';
import 'audio/feedback_service.dart';
import 'audio/local_audio_backend.dart';
import 'design/app_theme.dart';
import 'levels/level_catalog.dart';
import 'modes/generation_service.dart';
import 'modes/mode_controller.dart';
import 'modes/mode_repository.dart';
import 'modes/mode_store.dart';
import 'storage/app_repository.dart';
import 'storage/preferences_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  try {
    final catalog = LevelCatalog.fromJson(
      jsonDecode(await rootBundle.loadString('assets/levels/campaign.json'))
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
      levelOrder: catalog.ids,
    );
    final modeController = ModeController(
      repository: ModeRepository(
        PreferencesModeStore(SharedPreferencesAsync()),
      ),
      service: GenerationService(assetLoader: rootBundle.loadString),
    );
    runApp(
      DeadButtonApp(
        controller: controller,
        level: catalog.levels.first,
        catalog: catalog,
        modeController: modeController,
      ),
    );
  } on Object {
    runApp(
      MaterialApp(
        theme: AppTheme.forBrightness(Brightness.light),
        darkTheme: AppTheme.forBrightness(Brightness.dark),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 48),
                    const SizedBox(height: 24),
                    const Text(
                      'DEAD BUTTON konnte die Spieldaten nicht laden.',
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => unawaited(main()),
                      child: const Text('ERNEUT VERSUCHEN'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _UnavailableStore implements KeyValueStore {
  @override
  String? read(String key) => throw StateError('Local storage unavailable.');
  @override
  Future<void> write(String key, String value) async {
    throw StateError('Local storage unavailable.');
  }
}
