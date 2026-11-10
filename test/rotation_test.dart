import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dead_button/game/engine/scene_renderer.dart';
import 'package:dead_button/game/objects/geometry.dart';
import 'package:dead_button/game/simulation/fixed_step_clock.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> rotorData({
  Map<String, dynamic> object = const {},
  Map<String, dynamic> level = const {},
}) => {
  'schemaVersion': 2,
  'id': 'rotor',
  'title': 'Rotor',
  'source': 'generated',
  'seed': 42,
  'generatorVersion': 'g1',
  'width': 800,
  'height': 1000,
  'pulseRadius': 5,
  'pulseSpeed': 1,
  'path': [
    [50, 950],
    [50, 50],
  ],
  'objects': [
    {
      'id': 'r1',
      'label': 'A',
      'motion': 'rotation',
      'axis': 'vertical',
      'fixed': 400,
      'min': 400,
      'max': 400,
      'width': 20,
      'height': 200,
      'halfPeriodTicks': 32,
      'initialPhase': 0,
      'allowedTools': ['pause', 'rewind', 'reset'],
      ...object,
    },
  ],
  'tools': {'pause': 2, 'rewind': 2, 'reset': 2},
  ...level,
};

void step(PulseSimulation simulation, int ticks) {
  for (var i = 0; i < ticks; i++) {
    simulation.step();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('rotors accept a fixed center and rotate their full rod bounds', () {
    final level = LevelDefinition.fromJson(rotorData());
    final rotor = level.objects.single;
    expect(rotor.positionAtTick(0), const WorldPoint(400, 400));
    expect(rotor.positionAtTick(16), const WorldPoint(400, 400));
    final horizontal = rotor.rectAtTick(0);
    expect(
      [horizontal.left, horizontal.top, horizontal.width, horizontal.height],
      [300, 390, 200, 20],
    );
    final vertical = rotor.rectAtTick(16);
    expect(
      [vertical.left, vertical.top, vertical.width, vertical.height],
      [390, 300, 20, 200],
    );
    expect(LevelDefinition.fromJson(level.toJson()).toJson(), level.toJson());
    expect((rotor.toJson())['motion'], 'rotation');
  });

  test('unknown motion types cannot silently become linear barriers', () {
    expect(
      () => LevelDefinition.fromJson(
        rotorData(object: {'motion': 'spiral', 'min': 300, 'max': 500}),
      ),
      throwsFormatException,
    );
  });

  test(
    'integer rotor phases make a full clockwise cycle and preserve offsets',
    () {
      final rotor = LevelDefinition.fromJson(rotorData()).objects.single;
      expect(rotor.isRotating, isTrue);
      for (final sample in <(int, WorldPoint)>[
        (0, const WorldPoint(1024, 0)),
        (2, const WorldPoint(1004, 200)),
        (8, const WorldPoint(724, 724)),
        (16, const WorldPoint(0, 1024)),
        (32, const WorldPoint(-1024, 0)),
        (48, const WorldPoint(0, -1024)),
        (64, const WorldPoint(1024, 0)),
        (64000002, const WorldPoint(1004, 200)),
      ]) {
        expect(rotor.rotationVectorAtTick(sample.$1), sample.$2);
        expect(rotor.directionAtTick(sample.$1), 1);
      }
      final offset = LevelDefinition.fromJson(
        rotorData(object: {'initialPhase': 16, 'axis': 'horizontal'}),
      ).objects.single;
      expect(offset.rotationVectorAtTick(0), const WorldPoint(0, 1024));
      expect(offset.rotationVectorAtTick(48), const WorldPoint(1024, 0));
      expect(offset.positionAtTick(48), const WorldPoint(400, 400));
    },
  );

  test('rotor validation checks the full sweep and consistent dimensions', () {
    for (final invalid in [
      {'max': 450},
      {'fixed': 80},
      {'min': 80, 'max': 80},
      {'width': 220},
      {'halfPeriodTicks': 0},
      {'initialPhase': 64},
    ]) {
      expect(
        () => LevelDefinition.fromJson(rotorData(object: invalid)),
        throwsFormatException,
        reason: '$invalid',
      );
    }
    expect(
      LevelDefinition.fromJson(
        rotorData(object: {'fixed': 100}),
      ).objects.single.positionAtTick(5),
      const WorldPoint(100, 400),
    );
  });

  test(
    'a fast half turn sweeps through a pulse between clear endpoint poses',
    () {
      final simulation = PulseSimulation(
        LevelDefinition.fromJson(
          rotorData(
            object: {'halfPeriodTicks': 1, 'width': 10},
            level: {
              'path': [
                [400, 320],
                [401, 320],
              ],
            },
          ),
        ),
      )..start();
      simulation.step();
      expect(simulation.state.status, SimulationStatus.lost);
    },
  );

  test('the static diagonal capsule leaves its bounding-box corners clear', () {
    final simulation = PulseSimulation(
      LevelDefinition.fromJson(
        rotorData(
          object: {'initialPhase': 8, 'startAfterDistance': 20},
          level: {
            'path': [
              [340, 460],
              [360, 460],
            ],
          },
        ),
      ),
    )..start();
    step(simulation, 20);
    expect(simulation.state.status, SimulationStatus.won);
  });

  test(
    'a rotor catches the circular arc beyond the chord between two poses',
    () {
      final simulation = PulseSimulation(
        LevelDefinition.fromJson(
          rotorData(
            object: {
              'fixed': 1000,
              'min': 1000,
              'max': 1000,
              'height': 1800,
              'width': 2,
              'halfPeriodTicks': 16,
            },
            level: {
              'width': 2000,
              'height': 2000,
              'pulseRadius': 1,
              'path': [
                [1895, 1088],
                [1895, 1089],
              ],
            },
          ),
        ),
      )..start();
      simulation.step();
      expect(simulation.state.status, SimulationStatus.lost);
    },
  );

  test(
    'RESET teleports to its initial angle without sweeping the old angle',
    () {
      final simulation =
          PulseSimulation(
              LevelDefinition.fromJson(
                rotorData(
                  object: {'halfPeriodTicks': 2},
                  level: {
                    'path': [
                      [400, 230],
                      [400, 350],
                    ],
                    'pulseSpeed': 40,
                  },
                ),
              ),
            )
            ..start()
            ..schedule(
              const ToolCommand(tick: 2, tool: GameTool.reset, targetId: 'r1'),
            );
      step(simulation, 2);
      expect(simulation.state.status, SimulationStatus.running);
      expect(simulation.state.objects['r1']!.motionTick, 0);
      expect(simulation.state.pulse, const WorldPoint(400, 310));
    },
  );

  test('a fast pulse cannot tunnel through a paused rod', () {
    final simulation =
        PulseSimulation(
            LevelDefinition.fromJson(
              rotorData(
                level: {
                  'path': [
                    [250, 400],
                    [550, 400],
                  ],
                  'pulseSpeed': 300,
                },
              ),
            ),
          )
          ..start()
          ..schedule(
            const ToolCommand(tick: 1, tool: GameTool.pause, targetId: 'r1'),
          );
    simulation.step();
    expect(simulation.state.status, SimulationStatus.lost);
    expect(simulation.actionLog.single.accepted, isTrue);
  });

  test('PAUSE spans activation and freezes a rotor for exactly 180 ticks', () {
    final simulation =
        PulseSimulation(
            LevelDefinition.fromJson(
              rotorData(object: {'startAfterDistance': 100}),
            ),
          )
          ..start()
          ..schedule(
            const ToolCommand(tick: 20, tool: GameTool.pause, targetId: 'r1'),
          );
    step(simulation, 100);
    expect(simulation.state.objects['r1']!.activated, isFalse);
    simulation.step();
    expect(simulation.state.objects['r1']!.activated, isTrue);
    step(simulation, 98);
    expect(simulation.state.objects['r1']!.motionTick, 0);
    expect(simulation.state.objects['r1']!.pauseTicks, 0);
    simulation.step();
    expect(simulation.state.objects['r1']!.motionTick, 1);
    expect(simulation.state.distance, 200);
  });

  test('rotor REWIND restores actual history across PAUSE and RESET', () {
    final simulation = PulseSimulation(LevelDefinition.fromJson(rotorData()))
      ..start()
      ..schedule(
        const ToolCommand(tick: 20, tool: GameTool.pause, targetId: 'r1'),
      )
      ..schedule(
        const ToolCommand(tick: 220, tool: GameTool.reset, targetId: 'r1'),
      )
      ..schedule(
        const ToolCommand(tick: 300, tool: GameTool.rewind, targetId: 'r1'),
      );
    step(simulation, 250);
    final restored = PulseSimulation(simulation.level)
      ..restoreSnapshot(simulation.exportSnapshot());
    step(simulation, 50);
    step(restored, 50);
    expect(simulation.state.objects['r1']!.motionTick, 19);
    expect(simulation.state.distance, 300);
    expect(simulation.state.remainingUses[GameTool.pause], 1);
    expect(simulation.state.remainingUses[GameTool.reset], 1);
    expect(simulation.state.remainingUses[GameTool.rewind], 1);
    expect(restored.exportSnapshot(), simulation.exportSnapshot());
    simulation.step();
    expect(simulation.state.objects['r1']!.motionTick, 20);
  });

  test(
    'rotor inputs replay identically across frame rates and long frames',
    () {
      Map<String, Object?> play(List<double> frames) {
        final simulation =
            PulseSimulation(LevelDefinition.fromJson(rotorData()))
              ..start()
              ..schedule(
                const ToolCommand(
                  tick: 20,
                  tool: GameTool.pause,
                  targetId: 'r1',
                ),
              )
              ..schedule(
                const ToolCommand(
                  tick: 220,
                  tool: GameTool.reset,
                  targetId: 'r1',
                ),
              )
              ..schedule(
                const ToolCommand(
                  tick: 300,
                  tool: GameTool.rewind,
                  targetId: 'r1',
                ),
              );
        final clock = FixedStepClock();
        for (final frame in frames) {
          clock.advance(frame, simulation.step);
        }
        return simulation.exportSnapshot();
      }

      final expected = play(List.filled(360, 1 / 60));
      expect(play(List.filled(180, 1 / 30)), expected);
      expect(play(List.filled(720, 1 / 120)), expected);
      expect(play([0.25, 1.75, 4]), expected);
    },
  );

  test(
    'native rotor targets follow the rotated rod bounds with a 48dp minimum',
    () {
      final level = LevelDefinition.fromJson(rotorData());
      final viewport = SceneViewport(level, const Size(800, 1000));
      final horizontal = viewport.targetRect(
        level.objects.single,
        const ObjectState(),
        const Size(800, 1000),
      );
      final vertical = viewport.targetRect(
        level.objects.single,
        const ObjectState(motionTick: 16),
        const Size(800, 1000),
      );
      expect(horizontal.width, 212);
      expect(horizontal.height, 48);
      expect(vertical.width, 48);
      expect(vertical.height, 212);
      expect(horizontal.center, const Offset(400, 400));
      expect(vertical.center, horizontal.center);
    },
  );

  test(
    'renderer paints a diagonal rod and leaves its bounding-box corners clear',
    () async {
      final level = LevelDefinition.fromJson(
        rotorData(object: {'initialPhase': 8}),
      );
      final colors = ColorScheme.fromSeed(seedColor: Colors.blue);
      final recorder = ui.PictureRecorder();
      SceneRenderer(level, colors).paint(
        Canvas(recorder),
        const Size(800, 1000),
        pulse: const WorldPoint(50, 950),
        objects: {'r1': const ObjectState()},
      );
      final picture = recorder.endRecording();
      final image = await picture.toImage(800, 1000);
      final pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      Color pixel(int x, int y) {
        final offset = (y * 800 + x) * 4;
        return Color.fromARGB(
          pixels.getUint8(offset + 3),
          pixels.getUint8(offset),
          pixels.getUint8(offset + 1),
          pixels.getUint8(offset + 2),
        );
      }

      expect(pixel(445, 445), colors.tertiary);
      expect(pixel(445, 355), colors.surfaceContainer);
      image.dispose();
      picture.dispose();
    },
  );

  test(
    'all authored level serialization stays byte-identical to the old core',
    () {
      final old =
          jsonDecode(
                File(
                  'test/fixtures/pre_rotation_campaign_serialization.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      final campaign =
          jsonDecode(File('assets/levels/campaign.json').readAsStringSync())
              as Map<String, dynamic>;
      for (final raw in campaign['levels'] as List<dynamic>) {
        final level = LevelDefinition.fromJson(raw as Map<String, dynamic>);
        expect(jsonEncode(level.toJson()), old[level.id], reason: level.id);
      }
    },
  );

  test(
    'a pre-rotation live snapshot restores its signature, history and commands',
    () {
      final fixture =
          jsonDecode(
                File(
                  'test/fixtures/pre_rotation_running_snapshot.json',
                ).readAsStringSync(),
              )
              as Map<String, dynamic>;
      final campaign =
          jsonDecode(File('assets/levels/campaign.json').readAsStringSync())
              as Map<String, dynamic>;
      final raw = (campaign['levels'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .singleWhere((e) => e['id'] == 'level_18');
      final simulation = PulseSimulation(LevelDefinition.fromJson(raw))
        ..restoreSnapshot(fixture['snapshot'] as Map<String, dynamic>);
      expect(simulation.state.tick, 249);
      expect(simulation.state.status, SimulationStatus.running);
      while (simulation.state.status == SimulationStatus.running) {
        simulation.step();
      }
      expect(simulation.exportSnapshot(), fixture['finalSnapshot']);
      expect(simulation.state.status, SimulationStatus.won);
    },
  );
}
