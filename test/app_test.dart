import 'package:dead_button/app/dead_button_app.dart';
import 'package:dead_button/settings/app_settings.dart';
import 'package:dead_button/storage/app_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fixtures.dart';
import 'support/memory_store.dart';

Future<void> settleRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

void main() {
  testWidgets('home routes to levels, settings and the playable scene', (
    tester,
  ) async {
    final controller = fixtureController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      DeadButtonApp(controller: controller, level: fixtureLevel()),
    );
    expect(find.text('DEAD BUTTON'), findsOneWidget);
    expect(find.text('THE UI IS THE GAME.'), findsOneWidget);
    await tester.ensureVisible(find.text('LEVELS'));
    await tester.tap(find.text('LEVELS'));
    await settleRoute(tester);
    expect(find.text('Erstkontakt'), findsOneWidget);
    expect(find.text('Gesperrt · Phase 2'), findsNWidgets(2));
    final lockedCard = find.ancestor(
      of: find.text('Zeitversatz'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: lockedCard, matching: find.byType(InkWell)),
      findsOneWidget,
    );
    await tester.tap(find.text('Zeitversatz'));
    await settleRoute(tester);
    expect(find.text('Dein Timing. Dein Weg.'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settleRoute(tester);
    await tester.ensureVisible(find.text('EINSTELLUNGEN'));
    await tester.tap(find.text('EINSTELLUNGEN'));
    await settleRoute(tester);
    expect(find.text('Musik'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settleRoute(tester);
    await tester.ensureVisible(find.text('SPIELEN'));
    await tester.tap(find.text('SPIELEN'));
    await settleRoute(tester);
    expect(find.text('STARTEN'), findsOneWidget);
    expect(find.byTooltip('Neustart'), findsOneWidget);
    await tester.tap(find.byTooltip('Spielanleitung'));
    await settleRoute(tester);
    expect(find.text('Mach Platz für PULSE.'), findsOneWidget);
    await tester.tap(find.text('VERSTANDEN'));
    await settleRoute(tester);
    await tester.tap(find.text('STARTEN'));
    await tester.pump();
    expect(find.text('PAUSE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings controls update theme and persist every flag', (
    tester,
  ) async {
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
    final currentRoute = ModalRoute.of(tester.element(find.text('Musik')))!;
    expect(currentRoute.transitionDuration, Duration.zero);
  });

  testWidgets(
    'a locally completed level is shown as completed after reloading',
    (tester) async {
      final store = MemoryStore();
      final before = fixtureController(store);
      await before.completeLevel('first_contact');
      before.dispose();
      final reloaded = fixtureController(store);
      addTearDown(reloaded.dispose);
      await tester.pumpWidget(
        DeadButtonApp(controller: reloaded, level: fixtureLevel()),
      );
      await tester.ensureVisible(find.text('LEVELS'));
      await tester.tap(find.text('LEVELS'));
      await settleRoute(tester);
      expect(find.text('Abgeschlossen'), findsOneWidget);
      expect(find.text('Gesperrt · Phase 2'), findsNWidgets(2));
    },
  );

  for (final size in [
    const Size(320, 568),
    const Size(568, 320),
    const Size(1200, 800),
  ]) {
    testWidgets('all screens remain usable at $size with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = fixtureController();
      await controller.updateSettings(
        controller.settings.copyWith(reduceMotion: true),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: const TextScaler.linear(1.8),
          ),
          child: DeadButtonApp(controller: controller, level: fixtureLevel()),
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
          final pause = tester.getRect(
            find.byKey(const ValueKey('primary-game-action')),
          );
          expect(scene.height, greaterThan(48));
          expect(scene.top, greaterThanOrEqualTo(0));
          expect(scene.bottom, lessThanOrEqualTo(size.height));
          expect(pause.bottom, lessThanOrEqualTo(size.height));
          expect(scene.overlaps(pause), isFalse);
          expect(find.text('PAUSE').hitTestable(), findsOneWidget);
        }
        await tester.tap(find.byType(BackButton));
        await settleRoute(tester);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
