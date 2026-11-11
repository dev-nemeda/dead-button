import 'dart:ui' as ui;

import 'package:dead_button/app/app_controller.dart';
import 'package:dead_button/audio/feedback_service.dart';
import 'package:dead_button/design/app_theme.dart';
import 'package:dead_button/game/engine/dead_button_game.dart';
import 'package:dead_button/game/engine/game_session.dart';
import 'package:dead_button/game/engine/scene_renderer.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:dead_button/screens/game_screen.dart';
import 'package:dead_button/settings/app_settings.dart';
import 'package:dead_button/storage/app_repository.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_store.dart';

LevelDefinition interactionLevel() => LevelDefinition.fromJson({
  'schemaVersion': 2,
  'id': 'interaction',
  'title': 'Werkzeugraum',
  'number': 1,
  'chapter': 1,
  'intro': 'Wähle ein Werkzeug und ein Objekt.',
  'challenge': 'PULSE folgt seinem Weg.',
  'source': 'authored',
  'width': 720,
  'height': 1000,
  'pulseRadius': 12,
  'pulseSpeed': 1,
  'path': [
    [100, 900],
    [100, 100],
  ],
  'objects': [
    for (final entry in [('b1', 340), ('b2', 600)])
      {
        'id': entry.$1,
        'label': entry.$1 == 'b1' ? 'A' : 'B',
        'axis': entry.$1 == 'b1' ? 'vertical' : 'horizontal',
        'fixed': entry.$2,
        'min': 300,
        'max': 500,
        'width': 28,
        'height': 100,
        'halfPeriodTicks': 200,
        'allowedTools': ['pause', 'rewind', 'reset'],
      },
  ],
  'tools': {'pause': 1, 'rewind': 1, 'reset': 1},
});

Future<GameSession> mountGame(
  WidgetTester tester, {
  AppController? controller,
  LevelDefinition? level,
}) async {
  final ownedController =
      controller ??
      AppController(
        AppRepository(MemoryStore()),
        FeedbackService(null),
        levelOrder: ['interaction'],
      );
  if (controller == null) addTearDown(ownedController.dispose);
  await ownedController.updateSettings(
    ownedController.settings.copyWith(tempo: GameTempo.original),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.forBrightness(Brightness.dark),
      home: GameScreen(
        controller: ownedController,
        level: level ?? interactionLevel(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  final game = tester.widget<GameWidget<DeadButtonGame>>(
    find.byType(GameWidget<DeadButtonGame>),
  );
  return game.game!.session;
}

void main() {
  test('the ready scene does not flash a tool effect before an input', () async {
    final level = interactionLevel();
    final colors = AppTheme.forBrightness(Brightness.dark).colorScheme;
    final recorder = ui.PictureRecorder();
    SceneRenderer(level, colors).paint(
      Canvas(recorder),
      const Size(720, 1000),
      pulse: level.path.first,
      objects: {
        for (final object in level.objects) object.id: const ObjectState(),
      },
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(720, 1000);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    // Empty room immediately beside A; an effect outline would cover this pixel.
    final index = (300 * 720 + 317) * 4;
    final surface = colors.surfaceContainer.toARGB32();
    expect(
      [for (var i = 0; i < 4; i++) bytes.getUint8(index + i)],
      [(surface >> 16) & 255, (surface >> 8) & 255, surface & 255, 255],
    );
    image.dispose();
    picture.dispose();
  });

  test('phone scene annotations retain readable screen-space glyphs', () async {
    final base = interactionLevel();
    final level = LevelDefinition.fromJson({
      ...base.toJson(),
      'path': [
        [100, 700],
        [100, 100],
      ],
    });
    final colors = AppTheme.forBrightness(
      Brightness.dark,
    ).colorScheme.copyWith(onSurfaceVariant: const Color(0xFF00FF00));
    final recorder = ui.PictureRecorder();
    SceneRenderer(level, colors).paint(
      Canvas(recorder),
      const Size(231, 320),
      pulse: level.path.first,
      objects: {
        for (final object in level.objects) object.id: const ObjectState(),
      },
    );
    final picture = recorder.endRecording();
    final image = await picture.toImage(231, 320);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final inkRows = <int>{};
    // Isolate START below its ring. Other scene geometry uses different colors.
    for (var y = 234; y < 310; y++) {
      for (var x = 0; x < 150; x++) {
        final index = (y * 231 + x) * 4;
        if (bytes.getUint8(index) < 16 &&
            bytes.getUint8(index + 1) > 240 &&
            bytes.getUint8(index + 2) < 16) {
          inkRows.add(y);
        }
      }
    }
    expect(
      inkRows.length,
      greaterThanOrEqualTo(12),
      reason: 'START must not shrink with the 0.32 world scale.',
    );
    image.dispose();
    picture.dispose();
  });

  for (final fontScale in [1.0, 1.8]) {
    testWidgets(
      '320dp phone annotations use measured Material text at $fontScale scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = fontScale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final base = interactionLevel();
        final edgeLevel = LevelDefinition.fromJson({
          ...base.toJson(),
          'path': [
            [12, 988],
            [12, 12],
            [708, 12],
          ],
          'objects': [
            for (final object in base.objects)
              object.id == 'b2'
                  ? {...object.toJson(), 'fixed': 950, 'min': 600, 'max': 680}
                  : object.toJson(),
          ],
        });
        final session = await mountGame(tester, level: edgeLevel);
        final scene = tester.getSize(find.byKey(const ValueKey('game-scene')));
        final gameFinder = find.byType(GameWidget<DeadButtonGame>);
        final game = tester
            .widget<GameWidget<DeadButtonGame>>(gameFinder)
            .game!;
        final context = tester.element(gameFinder);
        final materialStyle = Theme.of(context).textTheme.labelMedium!;
        final annotations = game.renderer.layoutAnnotations(
          scene,
          objects: session.state.objects,
        );
        expect(annotations.map((a) => a.text), ['START', 'ZIEL', 'A', 'B']);
        for (final annotation in annotations) {
          final reference = TextPainter(
            text: TextSpan(text: annotation.text, style: materialStyle),
            textScaler: TextScaler.linear(fontScale),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            ellipsis: '…',
          )..layout(maxWidth: scene.width - 16);
          expect(reference.didExceedMaxLines, isFalse, reason: annotation.text);
          expect(annotation.bounds.width, closeTo(reference.width, 0.01));
          expect(annotation.bounds.height, closeTo(reference.height, 0.01));
          expect(
            annotation.painter.computeLineMetrics().single.height,
            closeTo(reference.computeLineMetrics().single.height, 0.01),
          );
          expect(annotation.bounds.left, greaterThanOrEqualTo(8 - 0.01));
          expect(annotation.bounds.top, greaterThanOrEqualTo(8 - 0.01));
          expect(
            annotation.bounds.right,
            lessThanOrEqualTo(scene.width - 8 + 0.01),
          );
          expect(
            annotation.bounds.bottom,
            lessThanOrEqualTo(scene.height - 8 + 0.01),
          );
          reference.dispose();
        }
        expect(
          annotations.first.bounds.bottom,
          closeTo(scene.height - 8, 0.01),
        );
        expect(annotations[1].bounds.top, closeTo(8, 0.01));
        // World zoom can shrink the room, but never its screen-space typography.
        final smaller = game.renderer.layoutAnnotations(
          scene / 1.1,
          objects: session.state.objects,
        );
        for (var i = 0; i < annotations.length; i++) {
          expect(
            smaller[i].painter.height,
            closeTo(annotations[i].painter.height, 0.01),
          );
        }
        for (final annotation in [...annotations, ...smaller]) {
          annotation.dispose();
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('three tools expose budgets and targets are at least 48dp', (
    tester,
  ) async {
    await mountGame(tester);
    for (final tool in GameTool.values) {
      expect(find.byKey(ValueKey('tool-${tool.name}')), findsOneWidget);
    }
    for (final id in ['b1', 'b2']) {
      final rect = tester.getRect(find.byKey(ValueKey('target-$id')));
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('tap tool then object freezes only that object and spends once', (
    tester,
  ) async {
    final session = await mountGame(tester);
    await tester.tap(find.text('STARTEN'));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.byKey(const ValueKey('tool-pause')));
    await tester.pump();
    expect(session.selectedTool, GameTool.pause);
    await tester.tap(find.byKey(const ValueKey('target-b1')));
    await tester.pump();
    session.advance(1 / 60);
    await tester.pump();
    expect(session.state.objects['b1']!.pauseTicks, greaterThan(0));
    expect(session.state.objects['b2']!.pauseTicks, 0);
    expect(session.state.remainingUses[GameTool.pause], 0);
    expect(find.byKey(const ValueKey('pause-timer-b1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tool-rewind')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('target-b1')));
    await tester.pump();
    expect(session.state.remainingUses[GameTool.rewind], 1);
    expect(find.text('Objekt ist bereits eingefroren.'), findsOneWidget);
  });

  testWidgets('drag tool to a native target applies the selected effect', (
    tester,
  ) async {
    final session = await mountGame(tester);
    await tester.tap(find.text('STARTEN'));
    await tester.pump(const Duration(seconds: 3));
    final start = tester.getCenter(find.byKey(const ValueKey('tool-reset')));
    final target = tester.getCenter(find.byKey(const ValueKey('target-b2')));
    await tester.dragFrom(start, target - start);
    await tester.pump();
    session.advance(1 / 60);
    await tester.pump();
    expect(session.state.objects['b2']!.lastTool, GameTool.reset);
    expect(session.state.remainingUses[GameTool.reset], 0);
    expect(session.state.objects['b1']!.lastTool, isNull);
  });
  testWidgets('tap-only mode keeps targeting and removes drag controls', (
    tester,
  ) async {
    final controller = AppController(
      AppRepository(MemoryStore()),
      FeedbackService(null),
      levelOrder: ['interaction'],
    );
    addTearDown(controller.dispose);
    await controller.updateSettings(
      controller.settings.copyWith(inputMode: InputMode.tapOnly),
    );
    final session = await mountGame(tester, controller: controller);
    await tester.tap(find.text('STARTEN'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(Draggable<GameTool>), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tool-rewind')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('target-b2')));
    await tester.pump();
    session.advance(1 / 60);
    await tester.pump();
    expect(session.state.objects['b2']!.lastTool, GameTool.rewind);
  });

  testWidgets(
    'background and remount preserve a suspended run without time jumps',
    (tester) async {
      final controller = AppController(
        AppRepository(MemoryStore()),
        FeedbackService(null),
        levelOrder: ['interaction'],
      );
      addTearDown(controller.dispose);
      final session = await mountGame(tester, controller: controller);
      await tester.tap(find.text('STARTEN'));
      await tester.pump(const Duration(seconds: 3));
      session.advance(0.1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      final savedTick = session.state.tick;
      expect(session.suspended, isTrue);
      expect(controller.runForLevel('interaction')!['tick'], savedTick);
      session.advance(10);
      expect(session.state.tick, savedTick);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final restored = await mountGame(tester, controller: controller);
      expect(restored.suspended, isTrue);
      expect(restored.state.tick, savedTick);
      restored.advance(10);
      expect(restored.state.tick, savedTick);
      await tester.tap(find.text('FORTSETZEN'));
      await tester.pump();
      restored.advance(1 / 60);
      expect(restored.state.tick, savedTick + 1);
    },
  );

  testWidgets('native targets follow horizontal and vertical canvas objects', (
    tester,
  ) async {
    final session = await mountGame(tester);
    await tester.tap(find.text('STARTEN'));
    await tester.pump(const Duration(seconds: 3));
    session.advance(0.1);
    await tester.pump();
    final room = tester.getRect(find.byKey(const ValueKey('game-scene')));
    for (final object in session.simulation.level.objects) {
      final position = object.positionAtTick(
        session.state.objects[object.id]!.motionTick,
      );
      final target = tester.getRect(
        find.byKey(ValueKey('target-${object.id}')),
      );
      final scale = room.width / session.simulation.level.width;
      expect(target.center.dx, closeTo(room.left + position.x * scale, 0.01));
      expect(target.center.dy, closeTo(room.top + position.y * scale, 0.01));
    }
  });
  for (final mode in ['tap', 'drag']) {
    testWidgets(
      'overlapping 48dp targets apply a physical $mode to the closest object',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.8;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final base = interactionLevel();
        final close = LevelDefinition.fromJson({
          ...base.toJson(),
          'objects': [
            for (final object in base.objects)
              {
                ...object.toJson(),
                'axis': 'vertical',
                'fixed': object.id == 'b1' ? 340 : 420,
              },
          ],
        });
        final session = await mountGame(tester, level: close);
        await tester.tap(find.text('STARTEN'));
        await tester.pump(const Duration(seconds: 3));
        if (mode == 'tap') {
          await tester.tap(find.byKey(const ValueKey('tool-pause')));
          await tester.pump();
        }
        final room = tester.getRect(find.byKey(const ValueKey('game-scene')));
        final point = close.objects.first.positionAtTick(
          session.state.objects['b1']!.motionTick,
        );
        final center =
            room.topLeft +
            Offset(
              point.x * room.width / close.width,
              point.y * room.height / close.height,
            );
        expect(
          tester
              .getRect(find.byKey(const ValueKey('target-b2')))
              .contains(center),
          isTrue,
        );
        if (mode == 'tap') {
          await tester.tapAt(center);
        } else {
          final start = tester.getCenter(
            find.byKey(const ValueKey('tool-pause')),
          );
          await tester.dragFrom(start, center - start);
        }
        await tester.pump();
        session.advance(1 / 60);
        await tester.pump();
        expect(session.state.objects['b1']!.pauseTicks, greaterThan(0));
        expect(session.state.objects['b2']!.pauseTicks, 0);
      },
    );
  }

  for (final size in [const Size(320, 568), const Size(568, 320)]) {
    testWidgets('goal controls remain reachable at $size with large text', (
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
      final session = await mountGame(tester);
      await tester.tap(find.text('STARTEN'));
      await tester.pump(const Duration(seconds: 3));
      for (var i = 0; i < 54; i++) {
        session.advance(0.25);
      }
      await tester.pump();
      expect(find.text('Ziel erreicht'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('LEVELS'));
      await tester.pump();
      expect(find.text('LEVELS').hitTestable(), findsOneWidget);
      for (final key in [
        'primary-game-action',
        'tool-pause',
        'tool-rewind',
        'tool-reset',
      ]) {
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pump();
        final rect = tester.getRect(find.byKey(ValueKey(key)));
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(find.byKey(ValueKey(key)).hitTestable(), findsOneWidget);
        expect(rect.bottom, lessThanOrEqualTo(size.height - 24));
      }
    });
  }
}
