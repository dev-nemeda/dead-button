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
    'reopening the same level invalidates the outgoing screen token',
    () async {
      final controller = loadController(MemoryStore());
      addTearDown(controller.dispose);
      await controller.beginLevel('first_contact');
      final oldToken = controller.runToken;
      final oldRun = (PulseSimulation(
        fixtureLevel(),
      )..start()).exportSnapshot();
      await controller.saveRun(oldRun, runToken: oldToken);
      await controller.beginLevel('first_contact');
      final currentRun = {...oldRun, 'tick': 9};
      await controller.saveRun(currentRun, runToken: controller.runToken);
      expect(await controller.saveRun(oldRun, runToken: oldToken), isFalse);
      expect(
        await controller.completeLevel('first_contact', runToken: oldToken),
        isFalse,
      );
      expect(controller.runForLevel('first_contact'), currentRun);
      expect(controller.progress.completed, isEmpty);
      await controller.resetProgress();
      expect(await controller.saveRun(oldRun, runToken: oldToken), isFalse);
      expect(controller.runForLevel('first_contact'), isNull);
    },
  );

  test('an outgoing level cannot overwrite the newly selected run', () async {
    final store = MemoryStore();
    final controller = loadController(store);
    addTearDown(controller.dispose);
    final oldRun = (PulseSimulation(fixtureLevel())..start()).exportSnapshot();
    await controller.saveRun(oldRun);
    await controller.completeLevel('first_contact');
    await controller.beginLevel('level_02');
    final newRun = {...oldRun, 'levelId': 'level_02', 'tick': 12};
    await controller.saveRun(newRun);

    expect(await controller.saveRun(oldRun), isFalse);
    expect(controller.currentLevelId, 'level_02');
    expect(controller.runForLevel('level_02'), newRun);
    final reloaded = loadController(store);
    addTearDown(reloaded.dispose);
    expect(reloaded.currentLevelId, 'level_02');
    expect(reloaded.runForLevel('level_02'), newRun);
  });

  for (final started in [false, true]) {
    test(
      'a completed-room replay survives reload (started: $started)',
      () async {
        final store = MemoryStore();
        final controller = loadController(store);
        addTearDown(controller.dispose);
        await controller.completeLevel('first_contact');
        await controller.beginLevel('first_contact');
        final simulation = PulseSimulation(fixtureLevel());
        if (started) {
          simulation.start();
          for (var tick = 0; tick < 30; tick++) {
            simulation.step();
          }
        }
        await controller.saveRun(simulation.exportSnapshot());
        expect(controller.runForLevel('first_contact'), isNotNull);
        final reloaded = loadController(store);
        addTearDown(reloaded.dispose);
        final session = GameSession(
          level: fixtureLevel(),
          onWon: () {},
          onFeedback: (_) {},
          snapshot: reloaded.runForLevel('first_contact'),
        );
        addTearDown(session.dispose);
        expect(session.state.toJson(), simulation.state.toJson());
        expect(session.suspended, started);
        expect(reloaded.recommendedLevelId, 'first_contact');
        expect(reloaded.progress.completed, {'first_contact'});
        expect(reloaded.unlockedLevelIds, {'first_contact', 'level_02'});
        await reloaded.completeLevel('first_contact');
        expect(reloaded.runForLevel('first_contact'), isNull);
        expect(reloaded.progress.completed, {'first_contact'});
      },
    );
  }

  for (final status in ['won', 'lost']) {
    test('terminal $status snapshots never become resumable replays', () async {
      final store = MemoryStore();
      final repository = AppRepository(store)..load();
      await repository.save(
        const AppSettings(),
        {'first_contact'},
        unlocked: {'first_contact', 'level_02'},
        activeRun: {'levelId': 'first_contact', 'status': status},
      );
      final controller = loadController(store);
      addTearDown(controller.dispose);
      expect(controller.runForLevel('first_contact'), isNull);
      expect(controller.recommendedLevelId, 'level_02');
      expect(controller.progress.completed, {'first_contact'});
    });
  }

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
