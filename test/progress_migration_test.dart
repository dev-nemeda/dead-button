import 'dart:convert';

import 'package:dead_button/app/app_controller.dart';
import 'package:dead_button/audio/feedback_service.dart';
import 'package:dead_button/game/engine/game_session.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/progress/level_progress.dart';
import 'package:dead_button/settings/app_settings.dart';
import 'package:dead_button/storage/app_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/memory_store.dart';

const order = ['first_contact', 'level_02', 'level_03'];
AppController loadController(MemoryStore store) => AppController(
  AppRepository(store),
  FeedbackService(null),
  levelOrder: order,
);

void main() {
  test(
    'resume affordance notifies on a new run but not each checkpoint',
    () async {
      final controller = loadController(MemoryStore());
      var notifications = 0;
      controller.addListener(() => notifications++);
      final simulation = PulseSimulation(fixtureLevel())..start();
      await controller.saveRun(simulation.exportSnapshot());
      expect(notifications, 1);
      simulation.step();
      await controller.saveRun(simulation.exportSnapshot());
      expect(notifications, 1);
      controller.dispose();
    },
  );
  test(
    'unknown saved IDs are discarded without unlocking campaign content',
    () {
      final controller = loadController(
        MemoryStore({
          'snapshot': jsonEncode({
            'schemaVersion': 2,
            'settings': const AppSettings().toJson(),
            'completed': ['ghost'],
            'unlocked': ['ghost'],
            'currentLevelId': 'ghost',
            'activeRun': {'levelId': 'ghost', 'status': 'running'},
          }),
        }),
      );
      expect(controller.unlockedLevelIds, {'first_contact'});
      expect(controller.progress.completed, isEmpty);
      expect(
        controller.progress.availability('ghost'),
        LevelAvailability.locked,
      );
      expect(controller.currentLevelId, 'first_contact');
      expect(controller.runForLevel('ghost'), isNull);
      controller.dispose();
    },
  );
  test('schema1 migrates without losing completion or settings', () async {
    final store = MemoryStore({
      'snapshot': jsonEncode({
        'schemaVersion': 1,
        'settings': const AppSettings(music: false).toJson(),
        'completed': ['first_contact'],
      }),
    });
    final controller = loadController(store);
    expect(controller.settings.music, isFalse);
    expect(
      controller.progress.availability('first_contact'),
      LevelAvailability.completed,
    );
    expect(
      controller.progress.availability('level_02'),
      LevelAvailability.available,
    );
    expect(
      controller.progress.availability('level_03'),
      LevelAvailability.locked,
    );
    expect(controller.recommendedLevelId, 'level_02');
    await controller.retrySave();
    expect(
      (jsonDecode(store.read('snapshot')!)
          as Map<String, dynamic>)['schemaVersion'],
      2,
    );
    controller.dispose();
  });

  test(
    'sequential unlock, current level, control mode and reset persist',
    () async {
      final store = MemoryStore();
      final controller = loadController(store);
      expect(() => controller.beginLevel('level_03'), throwsArgumentError);
      await controller.completeLevel('first_contact');
      await controller.beginLevel('level_02');
      await controller.updateSettings(
        controller.settings.copyWith(inputMode: InputMode.tapOnly),
      );
      final reloaded = loadController(store);
      expect(reloaded.currentLevelId, 'level_02');
      expect(reloaded.settings.inputMode, InputMode.tapOnly);
      expect(reloaded.unlockedLevelIds, {'first_contact', 'level_02'});
      await reloaded.resetProgress();
      final reset = loadController(store);
      expect(reset.progress.completed, isEmpty);
      expect(reset.unlockedLevelIds, {'first_contact'});
      expect(reset.currentLevelId, 'first_contact');
      expect(reset.settings.inputMode, InputMode.tapOnly);
      controller.dispose();
      reloaded.dispose();
      reset.dispose();
    },
  );

  test(
    'an interrupted run and its real history survive a new app instance',
    () async {
      final store = MemoryStore();
      final controller = loadController(store);
      final simulation = PulseSimulation(fixtureLevel())..start();
      for (var i = 0; i < 60; i++) {
        simulation.step();
      }
      await controller.saveRun(simulation.exportSnapshot());
      final reloaded = loadController(store);
      final session = GameSession(
        level: fixtureLevel(),
        onWon: () {},
        onFeedback: (_) {},
        snapshot: reloaded.runForLevel('first_contact'),
      );
      expect(session.suspended, isTrue);
      session.advance(100);
      expect(session.state.tick, 60);
      session.startOrResume();
      session.advance(1 / 60);
      expect(session.state.tick, 61);
      expect(session.state.toJson(), (simulation..step()).state.toJson());
      session.dispose();
      controller.dispose();
      reloaded.dispose();
    },
  );

  test(
    'completion clears stale runs and unknown stored IDs never unlock content',
    () async {
      final store = MemoryStore();
      final controller = loadController(store);
      await controller.saveRun(
        (PulseSimulation(fixtureLevel())..start()).exportSnapshot(),
      );
      await controller.completeLevel('first_contact');
      expect(loadController(store).runForLevel('first_contact'), isNull);
      controller.dispose();
    },
  );
}
