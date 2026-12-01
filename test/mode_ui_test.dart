import 'dart:async';
import 'dart:convert';

import 'package:dead_button/app/dead_button_app.dart';
import 'package:dead_button/game/engine/dead_button_game.dart';
import 'package:dead_button/game/engine/game_session.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/generation/generated_level.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:dead_button/modes/generation_service.dart';
import 'package:dead_button/modes/mode_controller.dart';
import 'package:dead_button/modes/mode_repository.dart';
import 'package:dead_button/modes/mode_store.dart';
import 'package:dead_button/settings/app_settings.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/success_controls.dart';

void main() {
  test(
    'tool targeting freezes time until deselection, cancellation or use',
    () {
      final session = GameSession(
        level: fixtureLevel(),
        onWon: () {},
        onFeedback: (_) {},
      )..startOrResume();
      addTearDown(session.dispose);
      session.advance(0.2);
      session.selectTool(GameTool.pause);
      session.advance(10);
      expect(session.state.tick, 12);
      expect(session.isRunning, isTrue);
      session.selectTool(GameTool.pause);
      session.advance(1 / 60);
      expect(session.state.tick, 13);
      session.selectTool(GameTool.pause);
      session.cancelTool();
      session.advance(1 / 60);
      expect(session.state.tick, 14);
      session.selectTool(GameTool.pause);
      expect(session.applyTool(GameTool.pause, 'b1'), isTrue);
      session.advance(1 / 60);
      expect(session.state.tick, 15);
      expect(session.state.objects['b1']!.pauseTicks, greaterThan(0));
    },
  );

  for (final fps in [30, 120]) {
    test('calm tempo advances 42 simulation ticks per second at $fps fps', () {
      final session = GameSession(
        level: fixtureLevel(),
        playbackRate: GameTempo.calm.factor,
        onWon: () {},
        onFeedback: (_) {},
      )..startOrResume();
      addTearDown(session.dispose);
      for (var frame = 0; frame < fps; frame++) {
        session.advance(1 / fps);
      }
      expect(session.state.tick, 42);
    });
  }

  testWidgets(
    'countdown cancels cleanly and starts without a delayed frame jump',
    (tester) async {
      var attempts = 0;
      final session = GameSession(
        level: fixtureLevel(),
        startCountdown: const Duration(seconds: 3),
        onAttempt: () => attempts++,
        onWon: () {},
        onFeedback: (_) {},
      );
      addTearDown(session.dispose);
      session.startOrResume();
      expect(session.countdownSeconds, 3);
      expect(attempts, 0);
      session.advance(10);
      expect(session.state.tick, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(session.countdownSeconds, 1);
      session.suspend();
      await tester.pump(const Duration(seconds: 4));
      expect(session.isCountingDown, isFalse);
      expect(session.state.status, SimulationStatus.ready);
      expect(attempts, 0);
      session.startOrResume();
      await tester.pump(const Duration(seconds: 3));
      expect(session.isRunning, isTrue);
      expect(attempts, 1);
      session.advance(5);
      expect(session.state.tick, 0);
      session.advance(1 / 60);
      expect(session.state.tick, 1);
      session.suspend();
      session.startOrResume();
      expect(session.isCountingDown, isFalse);
      expect(attempts, 1);
    },
  );

  testWidgets('Infinite and Daily runs leave Story progress unchanged', (
    tester,
  ) async {
    final story = fixtureController();
    final modes = _modeController();
    addTearDown(story.dispose);
    addTearDown(modes.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: story,
        level: fixtureLevel(),
        modeController: modes,
      ),
    );
    await _settle(tester);
    await tester.ensureVisible(find.text('LEVELS'));
    await tester.tap(find.text('LEVELS'));
    await _settle(tester);
    expect(find.text('STORY'), findsOneWidget);
    expect(find.text('DAILY'), findsOneWidget);
    await tester.tap(find.text('INFINITE'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('open-infinite')));
    await tester.tap(find.byKey(const ValueKey('open-infinite')));
    await _settle(tester);
    var game = _game(tester)..pauseEngine();
    expect(find.textContaining('EINFACH'), findsWidgets);
    await _win(tester, game.session);
    await tester.pump();
    expect(modes.infiniteCompleted, {1});
    expectSuccessControls(tester, hasNext: true);
    expect(story.progress.completed, isEmpty);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('primary-game-action')),
        matching: find.text('WEITER'),
      ),
      findsOneWidget,
    );
    expect(find.text('LEVELS'), findsOneWidget);
    await tester.ensureVisible(find.text('WEITER'));
    await tester.tap(find.text('WEITER'));
    await _settle(tester);
    game = _game(tester)..pauseEngine();
    expect(find.textContaining('INFINITE 2'), findsOneWidget);
    expect(game.session.state.status, SimulationStatus.ready);
    await tester.tap(find.byType(BackButton));
    await _settle(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('open-daily')));
    await tester.tap(find.byKey(const ValueKey('open-daily')));
    await _settle(tester);
    game = _game(tester)..pauseEngine();
    await _win(tester, game.session);
    await tester.pump();
    expect(modes.daily.completed, isTrue);
    expect(modes.daily.attempts, 1);
    expect(find.textContaining('Tagesaufgabe geschafft'), findsOneWidget);
    expectSuccessControls(tester, hasNext: false);
    expect(find.text('WEITER'), findsNothing);
    expect(story.progress.completed, isEmpty);
    expect(story.unlockedLevelIds, {'first_contact'});
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('primary-game-action')),
        matching: find.text('LEVELS'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('replay-game-action')));
    await tester.pump();
    await _win(tester, game.session);
    expect(modes.daily.attempts, 2);
    expect(modes.daily.completed, isTrue);
  });

  testWidgets(
    'generated lifecycle checkpoints resume without another attempt',
    (tester) async {
      final story = fixtureController();
      final modes = _modeController();
      addTearDown(story.dispose);
      addTearDown(modes.dispose);
      await tester.pumpWidget(
        DeadButtonApp(
          controller: story,
          level: fixtureLevel(),
          modeController: modes,
        ),
      );
      await _openLevels(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('open-daily')));
      await tester.tap(find.byKey(const ValueKey('open-daily')));
      await _settle(tester);
      final game = _game(tester)..pauseEngine();
      expect(game.session.playbackRate, 0.7);
      await tester.tap(find.text('STARTEN'));
      await tester.pump(const Duration(seconds: 1));
      expect(modes.daily.attempts, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 4));
      expect(game.session.isCountingDown, isFalse);
      expect(game.session.state.status, SimulationStatus.ready);
      expect(modes.daily.attempts, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      game.session.startOrResume();
      await tester.pump(const Duration(seconds: 3));
      game.session.advance(0);
      game.session.advance(0.2);
      final tick = game.session.state.tick;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(game.session.suspended, isTrue);
      game.session.advance(10);
      expect(game.session.state.tick, tick);
      expect(modes.daily.attempts, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.tap(find.byType(BackButton));
      await _settle(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('open-daily')));
      await tester.tap(find.byKey(const ValueKey('open-daily')));
      await _settle(tester);
      final restored = _game(tester)..pauseEngine();
      expect(restored.session.state.tick, tick);
      expect(restored.session.suspended, isTrue);
      restored.session.startOrResume();
      expect(modes.daily.attempts, 1);
      expect(story.runForLevel('first_contact'), isNull);
    },
  );

  testWidgets('reset removes both progress stores and preserves settings', (
    tester,
  ) async {
    final story = fixtureController();
    await story.updateSettings(
      story.settings.copyWith(music: false, reduceMotion: true),
    );
    await story.completeLevel('first_contact');
    final store = _MemoryModeStore();
    final modes = _modeController(store: store);
    await modes.initialize();
    final infinite = (await modes.openInfinite())!;
    await modes.complete(infinite);
    final daily = (await modes.openDaily())!;
    modes.recordAttempt(daily);
    await modes.complete(daily);
    addTearDown(story.dispose);
    addTearDown(modes.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: story,
        level: fixtureLevel(),
        modeController: modes,
      ),
    );
    await tester.ensureVisible(find.text('EINSTELLUNGEN'));
    await tester.tap(find.text('EINSTELLUNGEN'));
    await _settle(tester);
    await tester.ensureVisible(find.text('SPIELSTAND ZURÜCKSETZEN'));
    await tester.tap(find.text('SPIELSTAND ZURÜCKSETZEN'));
    await tester.pump();
    await tester.tap(find.text('ZURÜCKSETZEN'));
    await _settle(tester);
    expect(story.progress.completed, isEmpty);
    expect(modes.infiniteCompleted, isEmpty);
    expect(modes.infiniteUnlocked, 1);
    expect(modes.daily.completed, isFalse);
    expect(modes.daily.attempts, 0);
    expect(story.settings.music, isFalse);
    expect(story.settings.reduceMotion, isTrue);
    final reloaded = _modeController(store: store);
    addTearDown(reloaded.dispose);
    await reloaded.initialize();
    expect(reloaded.infiniteHistory, isEmpty);
    expect(reloaded.daily.attempts, 0);
  });

  testWidgets('history builds eight rows per page and opens stored levels', (
    tester,
  ) async {
    final story = fixtureController();
    final store = _MemoryModeStore();
    final modes = _modeController(store: store);
    await modes.initialize();
    for (var i = 0; i < 10; i++) {
      final run = (await modes.openInfinite())!;
      await modes.complete(run);
    }
    addTearDown(story.dispose);
    addTearDown(modes.dispose);
    final reads = store.reads.length;
    await tester.pumpWidget(
      DeadButtonApp(
        controller: story,
        level: fixtureLevel(),
        modeController: modes,
      ),
    );
    await _openLevels(tester);
    await tester.tap(find.text('INFINITE'));
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const ValueKey('open-infinite-history')),
    );
    await tester.tap(find.byKey(const ValueKey('open-infinite-history')));
    await _settle(tester);
    expect(find.byType(ListTile), findsNWidgets(8));
    expect(store.reads.length, reads);
    await tester.ensureVisible(find.byKey(const ValueKey('history-next')));
    await tester.tap(find.byKey(const ValueKey('history-next')));
    await tester.pump();
    expect(find.byType(ListTile), findsNWidgets(2));
    final row = find.byType(ListTile).first;
    final title = (tester.widget<ListTile>(row).title! as Text).data!;
    await tester.ensureVisible(row);
    await tester.tap(row);
    await _settle(tester);
    final game = _game(tester)..pauseEngine();
    expect(find.text(title), findsOneWidget);
    expect(game.session.state.status, SimulationStatus.ready);
  });

  testWidgets('failed Daily loading can retry the same task', (tester) async {
    final story = fixtureController();
    var broken = true;
    final modes = _modeController(
      assetLoader: (path) async {
        if (broken) throw StateError('Asset temporarily unavailable');
        return _asset(path);
      },
    );
    addTearDown(story.dispose);
    addTearDown(modes.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: story,
        level: fixtureLevel(),
        modeController: modes,
      ),
    );
    await _openLevels(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('open-daily')));
    await tester.tap(find.byKey(const ValueKey('open-daily')));
    await _settle(tester);
    expect(find.byType(GameWidget<DeadButtonGame>), findsNothing);
    expect(find.text('ERNEUT VERSUCHEN'), findsOneWidget);
    broken = false;
    await tester.ensureVisible(find.text('ERNEUT VERSUCHEN'));
    await tester.tap(find.text('ERNEUT VERSUCHEN'));
    await _settle(tester);
    final game = _game(tester)..pauseEngine();
    expect(find.text('DAILY · 2026-11-10'), findsOneWidget);
    expect(game.session.state.status, SimulationStatus.ready);
    expect(modes.daily.attempts, 0);
  });

  testWidgets('failed next generation retries the same unlocked index', (
    tester,
  ) async {
    final story = fixtureController();
    final worker = _SwitchableWorker();
    final modes = _modeController(
      worker: worker,
      assetLoader: (_) async => throw StateError('Fallback unavailable'),
    );
    addTearDown(story.dispose);
    addTearDown(modes.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: story,
        level: fixtureLevel(),
        modeController: modes,
      ),
    );
    await _openLevels(tester);
    await tester.tap(find.text('INFINITE'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('open-infinite')));
    await tester.tap(find.byKey(const ValueKey('open-infinite')));
    await _settle(tester);
    final game = _game(tester)..pauseEngine();
    await _win(tester, game.session);
    await tester.pump();
    worker.fail = true;
    await tester.ensureVisible(find.text('WEITER'));
    await tester.tap(find.text('WEITER'));
    await _settle(tester);
    expect(find.text('ERNEUT VERSUCHEN'), findsOneWidget);
    expect(modes.infiniteUnlocked, 2);
    worker.fail = false;
    await tester.ensureVisible(find.text('ERNEUT VERSUCHEN'));
    await tester.tap(find.text('ERNEUT VERSUCHEN'));
    await _settle(tester);
    final next = _game(tester)..pauseEngine();
    expect(find.textContaining('INFINITE 2'), findsOneWidget);
    expect(next.session.state.status, SimulationStatus.ready);
  });

  testWidgets('generation has a disabled busy state with reduced motion', (
    tester,
  ) async {
    final story = fixtureController();
    await story.updateSettings(story.settings.copyWith(reduceMotion: true));
    final worker = _DelayedWorker();
    final modes = _modeController(worker: worker);
    addTearDown(story.dispose);
    addTearDown(modes.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: story,
        level: fixtureLevel(),
        modeController: modes,
      ),
    );
    await _openLevels(tester);
    await tester.tap(find.text('INFINITE'));
    await tester.pump();
    final open = find.byKey(const ValueKey('open-infinite'));
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pump();
    expect(tester.widget<FilledButton>(open).onPressed, isNull);
    expect(find.text('Aufgabe wird vorbereitet …'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byIcon(Icons.hourglass_top_rounded), findsOneWidget);
    worker.complete();
    await _settle(tester);
    _game(tester).pauseEngine();
    expect(modes.infiniteHistory.length, 1);
  });

  testWidgets(
    'late generation does not cover a subsequently opened Story room',
    (tester) async {
      final story = fixtureController();
      final worker = _DelayedWorker();
      final modes = _modeController(worker: worker);
      addTearDown(story.dispose);
      addTearDown(modes.dispose);
      await tester.pumpWidget(
        DeadButtonApp(
          controller: story,
          level: fixtureLevel(),
          modeController: modes,
        ),
      );
      await _openLevels(tester);
      await tester.tap(find.text('INFINITE'));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('open-infinite')));
      await tester.tap(find.byKey(const ValueKey('open-infinite')));
      await tester.pump();
      await tester.ensureVisible(find.text('STORY'));
      await tester.tap(find.text('STORY'));
      await tester.pump();
      await tester.ensureVisible(find.text(fixtureLevel().title));
      await tester.tap(find.text(fixtureLevel().title));
      await _settle(tester);
      _game(tester).pauseEngine();
      worker.complete();
      await _settle(tester);
      expect(find.textContaining('INFINITE 1'), findsNothing);
      expect(_game(tester).session.simulation.level.id, fixtureLevel().id);
    },
  );

  testWidgets('leaving during Next generation keeps Levels in front', (
    tester,
  ) async {
    final story = fixtureController();
    final worker = _DelayedWorker()..hold = false;
    final modes = _modeController(worker: worker);
    addTearDown(story.dispose);
    addTearDown(modes.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: story,
        level: fixtureLevel(),
        modeController: modes,
      ),
    );
    await _openLevels(tester);
    await tester.tap(find.text('INFINITE'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('open-infinite')));
    await tester.tap(find.byKey(const ValueKey('open-infinite')));
    await _settle(tester);
    final game = _game(tester)..pauseEngine();
    await _win(tester, game.session);
    await tester.pump();
    worker.hold = true;
    await tester.ensureVisible(find.text('WEITER'));
    await tester.tap(find.text('WEITER'));
    await tester.pump();
    await tester.ensureVisible(find.text('LEVELS'));
    await tester.tap(find.text('LEVELS'));
    await tester.pump();
    worker.complete();
    await _settle(tester);
    expect(find.textContaining('INFINITE 2'), findsNothing);
    expect(find.text('STORY'), findsOneWidget);
    expect(find.text('DAILY'), findsOneWidget);
  });

  for (final viaLevels in [true, false]) {
    testWidgets(
      'returning to Levels has one Back to Home (via Levels: $viaLevels)',
      (tester) async {
        final story = fixtureController();
        addTearDown(story.dispose);
        await tester.pumpWidget(
          DeadButtonApp(controller: story, level: fixtureLevel()),
        );
        if (viaLevels) {
          await _openLevels(tester);
          await tester.ensureVisible(find.text(fixtureLevel().title));
          await tester.tap(find.text(fixtureLevel().title));
        } else {
          await _settle(tester);
          await tester.tap(find.text('SPIELEN'));
        }
        await _settle(tester);
        final game = _game(tester)..pauseEngine();
        await _win(tester, game.session);
        await tester.pump();
        await tester.ensureVisible(find.text('LEVELS'));
        await tester.tap(find.text('LEVELS'));
        await _settle(tester);
        await tester.tap(find.byType(BackButton));
        await _settle(tester);
        expect(find.text('THE UI IS THE GAME.'), findsOneWidget);
        expect(find.text('Dein Timing. Dein Weg.'), findsNothing);
      },
    );
  }

  testWidgets(
    'foreground Daily card changes at UTC midnight without resuming',
    (tester) async {
      var now = DateTime.utc(2026, 11, 10, 23, 59, 50);
      final story = fixtureController();
      final modes = _modeController(now: () => now);
      addTearDown(story.dispose);
      addTearDown(modes.dispose);
      await tester.pumpWidget(
        DeadButtonApp(
          controller: story,
          level: fixtureLevel(),
          modeController: modes,
        ),
      );
      await _openLevels(tester);
      expect(find.text('2026-11-10 · UTC'), findsOneWidget);
      now = DateTime.utc(2026, 11, 11);
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('2026-11-11 · UTC'), findsOneWidget);
      expect(find.text('2026-11-10 · UTC'), findsNothing);
    },
  );

  testWidgets('late history replay cannot reopen a room after Back', (
    tester,
  ) async {
    final store = _MemoryModeStore();
    final original = _modeController(store: store);
    await original.initialize();
    final run = (await original.openInfinite())!;
    await original.complete(run);
    original.dispose();
    final story = fixtureController();
    final modes = _modeController(store: store);
    addTearDown(story.dispose);
    addTearDown(modes.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: story,
        level: fixtureLevel(),
        modeController: modes,
      ),
    );
    await _openLevels(tester);
    await tester.tap(find.text('INFINITE'));
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const ValueKey('open-infinite-history')),
    );
    await tester.tap(find.byKey(const ValueKey('open-infinite-history')));
    await _settle(tester);
    final gate = Completer<void>();
    store.readGate = gate.future;
    await tester.tap(find.byKey(const ValueKey('history-1')));
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    gate.complete();
    await _settle(tester);
    expect(find.byType(GameWidget<DeadButtonGame>), findsNothing);
    expect(find.byKey(const ValueKey('open-infinite-history')), findsOneWidget);
  });

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    testWidgets('mode screens fit $size at 1.8 text and system insets', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final story = fixtureController();
      await story.updateSettings(story.settings.copyWith(reduceMotion: true));
      final modes = _modeController();
      addTearDown(story.dispose);
      addTearDown(modes.dispose);
      await tester.pumpWidget(
        DeadButtonApp(
          controller: story,
          level: fixtureLevel(),
          modeController: modes,
        ),
      );
      await _openLevels(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('INFINITE'));
      await tester.tap(find.text('INFINITE'));
      await tester.pump();
      final open = find.byKey(const ValueKey('open-infinite'));
      await tester.ensureVisible(open);
      expect(tester.getSize(open).height, greaterThanOrEqualTo(48));
      await tester.tap(open);
      await _settle(tester);
      final game = _game(tester)..pauseEngine();
      await _win(tester, game.session);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('WEITER'));
      expect(find.text('WEITER').hitTestable(), findsOneWidget);
      for (final key in [
        'primary-game-action',
        'success-levels-action',
        'replay-game-action',
      ]) {
        final control = find.byKey(ValueKey(key));
        await tester.ensureVisible(control);
        await tester.pump();
        final rect = tester.getRect(control);
        expect(rect.width, greaterThanOrEqualTo(48));
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.bottom, lessThanOrEqualTo(size.height - 24));
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('attempts count new starts and terminal retries, never resumes', () {
    var attempts = 0;
    final session = GameSession(
      level: fixtureLevel(),
      onWon: () {},
      onFeedback: (_) {},
      onAttempt: () => attempts++,
    );
    addTearDown(session.dispose);

    expect(attempts, 0);
    session.startOrResume();
    expect(attempts, 1);
    session.startOrResume();
    expect(attempts, 1);
    session.advance(0.2);
    session.suspend();
    session.startOrResume();
    expect(attempts, 1);
    session.advance(10);
    expect(session.state.status, SimulationStatus.lost);
    session.startOrResume();
    expect(attempts, 2);
    session.restart();
    expect(attempts, 2);
    session.startOrResume();
    expect(attempts, 3);
  });

  test('restoring a running snapshot resumes without another attempt', () {
    final original = GameSession(
      level: fixtureLevel(),
      onWon: () {},
      onFeedback: (_) {},
    )..startOrResume();
    original.advance(0.2);
    final snapshot = original.simulation.exportSnapshot();
    original.dispose();
    var attempts = 0;
    final restored = GameSession(
      level: fixtureLevel(),
      onWon: () {},
      onFeedback: (_) {},
      onAttempt: () => attempts++,
      snapshot: Map<String, dynamic>.from(snapshot),
    );
    addTearDown(restored.dispose);
    restored.startOrResume();
    expect(restored.state.tick, 12);
    expect(attempts, 0);
    restored.restart();
    restored.startOrResume();
    expect(attempts, 1);
  });
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

Future<void> _openLevels(WidgetTester tester) async {
  await _settle(tester);
  await tester.ensureVisible(find.text('LEVELS'));
  await tester.tap(find.text('LEVELS'));
  await _settle(tester);
}

DeadButtonGame _game(WidgetTester tester) => tester
    .widget<GameWidget<DeadButtonGame>>(find.byType(GameWidget<DeadButtonGame>))
    .game!;

Future<void> _win(WidgetTester tester, GameSession session) async {
  session.startOrResume();
  await tester.pump(const Duration(seconds: 3));
  session.advance(0);
  session.simulation.schedule(
    const ToolCommand(tick: 90, tool: GameTool.pause, targetId: 'b1'),
  );
  session.advance(10);
  expect(session.state.status, SimulationStatus.won);
}

GeneratedLevel _challenge(int seed, Difficulty difficulty) => GeneratedLevel(
  level: LevelDefinition.fromJson({
    ...fixtureLevel().toJson(),
    'id': 'g1-${difficulty.name}-$seed',
    'source': 'generated',
    'seed': seed,
    'generatorVersion': 'g1',
  }),
  seed: seed,
  generatorVersion: 'g1',
  difficulty: difficulty,
  solution: const [ToolCommand(tick: 90, tool: GameTool.pause, targetId: 'b1')],
  assessment: const {},
  configuration: const {},
  fingerprint: const {},
);

ModeController _modeController({
  ModeStore? store,
  GenerationWorker? worker,
  Future<String> Function(String)? assetLoader,
  DateTime Function()? now,
}) => ModeController(
  repository: ModeRepository(store ?? _MemoryModeStore()),
  service: GenerationService(
    worker: worker ?? _FixtureWorker(),
    assetLoader: assetLoader ?? (path) async => _asset(path),
  ),
  now: now ?? () => DateTime.utc(2026, 11, 10),
);

String _asset(String path) => path.endsWith('index.json')
    ? jsonEncode({
        'schemaVersion': 1,
        'generatorVersion': 'g1',
        'fallbacks': {
          for (final difficulty in Difficulty.values)
            difficulty.name: ['assets/generated/g1/fixture.json'],
        },
        'daily': List.filled(366, 'assets/generated/g1/fixture.json'),
      })
    : jsonEncode(_challenge(42, Difficulty.easy).toJson());

final class _FixtureWorker implements GenerationWorker {
  @override
  Future<GenerationResult> generate(GenerationRequest request) async =>
      GenerationResult(
        level: _challenge(request.seed, request.difficulty),
        metrics: const {},
      );
}

final class _MemoryModeStore implements ModeStore {
  final values = <String, String>{};
  final reads = <String>[];
  Future<void>? readGate;

  @override
  Future<String?> read(String key) async {
    reads.add(key);
    await readGate;
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);
}

final class _DelayedWorker implements GenerationWorker {
  bool hold = true;
  final _result = Completer<GenerationResult>();
  GenerationRequest? _request;

  @override
  Future<GenerationResult> generate(GenerationRequest request) {
    if (!hold) return _FixtureWorker().generate(request);
    _request = request;
    return _result.future;
  }

  void complete() => _result.complete(
    GenerationResult(
      level: _challenge(_request!.seed, _request!.difficulty),
      metrics: const {},
    ),
  );
}

final class _SwitchableWorker implements GenerationWorker {
  bool fail = false;

  @override
  Future<GenerationResult> generate(GenerationRequest request) async {
    if (fail) throw StateError('Worker unavailable');
    return GenerationResult(
      level: _challenge(request.seed, request.difficulty),
      metrics: const {},
    );
  }
}
