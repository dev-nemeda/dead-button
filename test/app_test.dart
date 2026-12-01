import 'dart:convert';
import 'dart:io';

import 'package:dead_button/app/app_controller.dart';
import 'package:dead_button/app/dead_button_app.dart';
import 'package:dead_button/audio/feedback_service.dart';
import 'package:dead_button/game/engine/dead_button_game.dart';
import 'package:dead_button/levels/level_catalog.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/screens/levels_screen.dart';
import 'package:dead_button/settings/app_settings.dart';
import 'package:dead_button/storage/app_repository.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/memory_store.dart';
import 'support/success_controls.dart';

Future<void> settleRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

LevelCatalog screenCatalog() => LevelCatalog.fromJson(
  jsonDecode(File('assets/levels/campaign.json').readAsStringSync())
      as Map<String, dynamic>,
);

AppController screenController(LevelCatalog catalog, [MemoryStore? store]) =>
    AppController(
      AppRepository(store ?? MemoryStore()),
      FeedbackService(null),
      levelOrder: catalog.ids,
    );

void main() {
  testWidgets('WEITER retains the next run after the old route is disposed', (
    tester,
  ) async {
    final catalog = screenCatalog();
    final store = MemoryStore();
    final controller = screenController(catalog, store);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: controller,
        level: catalog.levels.first,
        catalog: catalog,
      ),
    );
    await tester.tap(find.text('SPIELEN'));
    await settleRoute(tester);
    final firstGame = tester
        .widget<GameWidget<DeadButtonGame>>(
          find.byType(GameWidget<DeadButtonGame>),
        )
        .game!;
    firstGame.pauseEngine();
    final firstSession = firstGame.session..startOrResume();
    await tester.pump(const Duration(seconds: 3));
    firstSession.advance(0);
    for (final action in catalog.levels.first.solution!.actions) {
      firstSession.simulation.schedule(action);
    }
    firstSession.advance(
      catalog.levels.first.solution!.maxTicks / 60 / firstSession.playbackRate,
    );
    await tester.pump();
    expect(firstSession.state.status, SimulationStatus.won);
    expectSuccessControls(tester, hasNext: true);
    await tester.tap(find.text('WEITER'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final nextGame = tester
        .widget<GameWidget<DeadButtonGame>>(
          find.byWidgetPredicate(
            (widget) =>
                widget is GameWidget<DeadButtonGame> &&
                widget.game!.session.simulation.level.id ==
                    catalog.levels[1].id,
          ),
        )
        .game!;
    nextGame.pauseEngine();
    final nextSession = nextGame.session..startOrResume();
    await tester.pump(const Duration(seconds: 3));
    nextSession.advance(0);
    nextSession.advance(0.1);
    nextSession.checkpoint();
    final nextTick = nextSession.state.tick;
    await settleRoute(tester);
    await controller.retrySave();
    expect(controller.currentLevelId, catalog.levels[1].id);
    expect(controller.runForLevel(catalog.levels[1].id)?['tick'], nextTick);
    final reloaded = screenController(catalog, store);
    addTearDown(reloaded.dispose);
    expect(reloaded.currentLevelId, catalog.levels[1].id);
    expect(reloaded.runForLevel(catalog.levels[1].id)?['tick'], nextTick);
    expect(tester.takeException(), isNull);
  });

  for (final theme in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('last Story room offers levels and replay in ${theme.name}', (
      tester,
    ) async {
      final catalog = screenCatalog();
      final controller = screenController(catalog);
      addTearDown(controller.dispose);
      await controller.updateSettings(
        controller.settings.copyWith(theme: theme, reduceMotion: true),
      );
      for (final level in catalog.levels.take(catalog.levels.length - 1)) {
        await controller.completeLevel(level.id);
      }
      await tester.pumpWidget(
        DeadButtonApp(
          controller: controller,
          level: catalog.levels.first,
          catalog: catalog,
        ),
      );
      await tester.tap(find.text('SPIELEN'));
      await settleRoute(tester);
      final game = tester
          .widget<GameWidget<DeadButtonGame>>(
            find.byType(GameWidget<DeadButtonGame>),
          )
          .game!;
      game.pauseEngine();
      final session = game.session..startOrResume();
      final last = catalog.levels.last;
      expect(session.simulation.level.id, last.id);
      await tester.pump(const Duration(seconds: 3));
      session.advance(0);
      for (final action in last.solution!.actions) {
        session.simulation.schedule(action);
      }
      session.advance(last.solution!.maxTicks / 60 / session.playbackRate);
      await tester.pump();
      expect(session.state.status, SimulationStatus.won);
      expectSuccessControls(tester, hasNext: false);
      await tester.ensureVisible(
        find.byKey(const ValueKey('replay-game-action')),
      );
      await tester.tap(find.byKey(const ValueKey('replay-game-action')));
      await tester.pump();
      expect(session.state.status, SimulationStatus.ready);
      expect(find.byKey(const ValueKey('tool-pause')), findsOneWidget);
      expect(controller.progress.completed, contains(last.id));
      session.startOrResume();
      await tester.pump(const Duration(seconds: 3));
      session.advance(0);
      for (final action in last.solution!.actions) {
        session.simulation.schedule(action);
      }
      session.advance(last.solution!.maxTicks / 60 / session.playbackRate);
      await tester.pump();
      expect(session.state.status, SimulationStatus.won);
      await tester.ensureVisible(
        find.byKey(const ValueKey('primary-game-action')),
      );
      await tester.tap(find.byKey(const ValueKey('primary-game-action')));
      await settleRoute(tester);
      expect(find.byType(LevelsScreen), findsOneWidget);
      expect(find.byType(GameWidget<DeadButtonGame>), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'campaign shows every chapter with only the first room unlocked',
    (tester) async {
      final catalog = screenCatalog();
      final controller = screenController(catalog);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        DeadButtonApp(
          controller: controller,
          level: catalog.levels.first,
          catalog: catalog,
        ),
      );
      await tester.ensureVisible(find.text('LEVELS'));
      await tester.tap(find.text('LEVELS'));
      await settleRoute(tester);
      for (final chapter in LevelCatalog.chapters.indexed) {
        expect(find.text('${chapter.$1 + 1} · ${chapter.$2}'), findsOneWidget);
      }
      for (final level in catalog.levels) {
        expect(find.byKey(ValueKey('level-${level.id}')), findsOneWidget);
      }
      expect(find.text('Gesperrt'), findsNWidgets(19));
      await tester.ensureVisible(find.text(catalog.levels[1].title));
      await tester.tap(find.text(catalog.levels[1].title));
      await settleRoute(tester);
      expect(find.text('STARTEN'), findsNothing);
    },
  );

  testWidgets('completion persists and unlocks exactly the next room', (
    tester,
  ) async {
    final catalog = screenCatalog();
    final store = MemoryStore();
    final before = screenController(catalog, store);
    await before.completeLevel(catalog.levels.first.id);
    before.dispose();
    final controller = screenController(catalog, store);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: controller,
        level: catalog.levels.first,
        catalog: catalog,
      ),
    );
    await tester.ensureVisible(find.text('LEVELS'));
    await tester.tap(find.text('LEVELS'));
    await settleRoute(tester);
    expect(find.text('Abgeschlossen'), findsOneWidget);
    expect(find.text('Gesperrt'), findsNWidgets(18));
    await tester.ensureVisible(find.text(catalog.levels[1].title));
    await tester.tap(find.text(catalog.levels[1].title));
    await settleRoute(tester);
    expect(find.textContaining(catalog.levels[1].title), findsOneWidget);
    expect(find.text('STARTEN'), findsOneWidget);
  });

  testWidgets('settings persist flags and tap-only controls', (tester) async {
    final store = MemoryStore();
    final controller = fixtureController(store);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      DeadButtonApp(controller: controller, level: fixtureLevel()),
    );
    await tester.ensureVisible(find.text('EINSTELLUNGEN'));
    await tester.tap(find.text('EINSTELLUNGEN'));
    await settleRoute(tester);
    await tester.tap(find.byType(DropdownButtonFormField<AppThemeMode>));
    await settleRoute(tester);
    await tester.tap(find.text('Hell').last);
    await settleRoute(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    await tester.ensureVisible(find.byType(DropdownButtonFormField<GameTempo>));
    await tester.tap(find.byType(DropdownButtonFormField<GameTempo>));
    await settleRoute(tester);
    await tester.tap(find.text('Original').last);
    await settleRoute(tester);
    await tester.ensureVisible(find.byType(DropdownButtonFormField<InputMode>));
    await tester.tap(find.byType(DropdownButtonFormField<InputMode>));
    await settleRoute(tester);
    await tester.tap(find.text('Nur Tippen').last);
    await settleRoute(tester);
    for (final label in [
      'Musik',
      'Soundeffekte',
      'Haptisches Feedback',
      'Animationen reduzieren',
    ]) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pump();
    }
    final settings = AppRepository(store).load().settings;
    expect(settings.theme, AppThemeMode.light);
    expect(settings.music, isFalse);
    expect(settings.soundEffects, isFalse);
    expect(settings.haptics, isFalse);
    expect(settings.reduceMotion, isTrue);
    expect(settings.inputMode, InputMode.tapOnly);
    expect(settings.tempo, GameTempo.original);
    final route = ModalRoute.of(tester.element(find.text('Musik')))!;
    expect(route.transitionDuration, Duration.zero);
  });

  testWidgets('reset is confirmed and privacy is available offline', (
    tester,
  ) async {
    final catalog = screenCatalog();
    final controller = screenController(catalog);
    await controller.completeLevel(catalog.levels.first.id);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      DeadButtonApp(
        controller: controller,
        level: catalog.levels.first,
        catalog: catalog,
      ),
    );
    await tester.ensureVisible(find.text('EINSTELLUNGEN'));
    await tester.tap(find.text('EINSTELLUNGEN'));
    await settleRoute(tester);
    await tester.ensureVisible(find.text('SPIELSTAND ZURÜCKSETZEN'));
    await tester.tap(find.text('SPIELSTAND ZURÜCKSETZEN'));
    await settleRoute(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('ABBRECHEN'));
    await settleRoute(tester);
    expect(controller.progress.completed, contains(catalog.levels.first.id));
    await tester.tap(find.text('SPIELSTAND ZURÜCKSETZEN'));
    await settleRoute(tester);
    await tester.tap(find.text('ZURÜCKSETZEN'));
    await settleRoute(tester);
    expect(controller.progress.completed, isEmpty);
    expect(controller.unlockedLevelIds, {catalog.levels.first.id});
    await tester.ensureVisible(find.text('Datenschutz'));
    await tester.tap(find.text('Datenschutz'));
    await settleRoute(tester);
    expect(
      find.textContaining('Keine Daten werden übertragen'),
      findsOneWidget,
    );
    expect(find.textContaining('App-Daten'), findsOneWidget);
    expect(find.text('DEAD BUTTON · 1.1.0'), findsOneWidget);
  });

  testWidgets('home resumes a saved run without advancing hidden time', (
    tester,
  ) async {
    final catalog = screenCatalog();
    final controller = screenController(catalog);
    addTearDown(controller.dispose);
    final simulation = PulseSimulation(catalog.levels.first)..start();
    for (var i = 0; i < 10; i++) {
      simulation.step();
    }
    await controller.saveRun(simulation.exportSnapshot());
    await tester.pumpWidget(
      DeadButtonApp(
        controller: controller,
        level: catalog.levels.first,
        catalog: catalog,
      ),
    );
    expect(find.text('FORTSETZEN'), findsOneWidget);
    await tester.ensureVisible(find.text('FORTSETZEN'));
    await tester.tap(find.text('FORTSETZEN'));
    await settleRoute(tester);
    expect(find.text('Spiel pausiert'), findsOneWidget);
    final before = controller.runForLevel(catalog.levels.first.id)!['tick'];
    await tester.pump(const Duration(seconds: 3));
    expect(controller.runForLevel(catalog.levels.first.id)!['tick'], before);
  });

  for (final size in [
    const Size(320, 568),
    const Size(568, 320),
    const Size(1200, 800),
  ]) {
    testWidgets('native screens stay usable at $size with 1.8 text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final catalog = screenCatalog();
      final controller = screenController(catalog);
      await controller.updateSettings(
        controller.settings.copyWith(reduceMotion: true),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        DeadButtonApp(
          controller: controller,
          level: catalog.levels.first,
          catalog: catalog,
        ),
      );
      for (final route in ['LEVELS', 'EINSTELLUNGEN', 'SPIELEN']) {
        await tester.ensureVisible(find.text(route));
        await tester.tap(find.text(route));
        await settleRoute(tester);
        expect(tester.takeException(), isNull, reason: '$route at $size');
        if (route == 'SPIELEN') {
          await tester.tap(find.text('STARTEN'));
          await tester.pump();
          final scene = tester.getRect(
            find.byKey(const ValueKey('game-scene')),
          );
          expect(scene.height, greaterThan(48));
          expect(scene.top, greaterThanOrEqualTo(0));
          expect(scene.bottom, lessThanOrEqualTo(size.height));
          for (final key in [
            'primary-game-action',
            'tool-pause',
            'tool-rewind',
            'tool-reset',
          ]) {
            final finder = find.byKey(ValueKey(key));
            final rect = tester.getRect(finder);
            expect(rect.bottom, lessThanOrEqualTo(size.height));
            expect(rect.width, greaterThanOrEqualTo(48));
            expect(rect.height, greaterThanOrEqualTo(48));
            expect(scene.overlaps(rect), isFalse);
          }
        }
        await tester.tap(find.byType(BackButton));
        await settleRoute(tester);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
