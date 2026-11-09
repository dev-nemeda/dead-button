import 'dart:convert';
import 'dart:io';

import 'package:dead_button/game/objects/geometry.dart';
import 'package:dead_button/game/simulation/fixed_step_clock.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:flutter_test/flutter_test.dart';

LevelDefinition testLevel() => LevelDefinition.fromJson(
  jsonDecode(File('assets/levels/first_contact.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('without intervention PULSE collides before reaching the goal', () {
    final simulation = PulseSimulation(testLevel())..start();
    for (var i = 0; i < 400; i++) {
      simulation.step();
    }
    expect(simulation.state.status, SimulationStatus.lost);
    expect(simulation.state.pulse.x, lessThan(560));
    expect(simulation.state.tick, lessThan(270));
  });

  test('PAUSE at tick 90 clears the barrier and reaches the real goal', () {
    final simulation = PulseSimulation(testLevel())
      ..start()
      ..schedule(const ToolCommand(tick: 90, tool: GameTool.pauseBarrier));
    for (var i = 0; i < 400; i++) {
      simulation.step();
    }
    expect(simulation.state.status, SimulationStatus.won);
    expect(simulation.state.pulse, const WorldPoint(900, 150));
    expect(simulation.state.tick, 270);
    // Phase2 PAUSE expires after180ticks; the barrier advances once at tick270.
    expect(simulation.state.barrierTick, 90);
    expect(simulation.state.barrierFrozen, isFalse);
  });

  test('30, 60, 120 Hz and a stalled frame reproduce the same tick input', () {
    Map<String, Object?> play(List<double> frames) {
      final simulation = PulseSimulation(testLevel())
        ..start()
        ..schedule(const ToolCommand(tick: 90, tool: GameTool.pauseBarrier));
      final clock = FixedStepClock();
      for (final frame in frames) {
        clock.advance(frame, simulation.step);
      }
      return simulation.state.toJson();
    }

    final expected = play(List.filled(300, 1 / 60));
    expect(play(List.filled(150, 1 / 30)), expected);
    expect(play(List.filled(600, 1 / 120)), expected);
    expect(play([0.125, 0.375, 2.5, 2]), expected);
    expect(expected['status'], 'won');
  });

  test('restart clears queued commands, time and the frozen barrier', () {
    final simulation = PulseSimulation(testLevel())
      ..start()
      ..schedule(const ToolCommand(tick: 90, tool: GameTool.pauseBarrier));
    for (var i = 0; i < 100; i++) {
      simulation.step();
    }
    simulation
      ..schedule(const ToolCommand(tick: 120, tool: GameTool.pauseBarrier))
      ..reset();
    expect(simulation.state.status, SimulationStatus.ready);
    expect(simulation.state.tick, 0);
    expect(simulation.state.barrierFrozen, isFalse);
    simulation.start();
    for (var i = 0; i < 400; i++) {
      simulation.step();
    }
    expect(simulation.state.status, SimulationStatus.lost);
  });

  test('commands cannot be silently injected into the past', () {
    final simulation = PulseSimulation(testLevel())
      ..start()
      ..step();
    expect(
      () => simulation.schedule(
        const ToolCommand(tick: 1, tool: GameTool.pauseBarrier),
      ),
      throwsArgumentError,
    );
  });

  test('clock retains substeps and rejects invalid elapsed time', () {
    var ticks = 0;
    final clock = FixedStepClock();
    clock.advance(1 / 120, () => ticks++);
    expect(ticks, 0);
    clock.advance(1 / 120, () => ticks++);
    expect(ticks, 1);
    expect(() => clock.advance(-1, () {}), throwsArgumentError);
    expect(() => clock.advance(double.nan, () {}), throwsArgumentError);
    clock.advance(1 / 120, () => ticks++);
    clock.reset();
    clock.advance(1 / 120, () => ticks++);
    expect(ticks, 1);
  });

  test('swept collision catches tunneling and respects rounded corners', () {
    const rect = WorldRect(left: 100, top: 100, width: 20, height: 100);
    expect(sweptCircleHitsRect(0, 150, 300, 150, 10, rect), isTrue);
    expect(sweptCircleHitsRect(0, 80, 300, 80, 10, rect), isFalse);
    expect(sweptCircleHitsRect(92, 92, 92, 92, 10, rect), isFalse);
    expect(sweptCircleHitsRect(100, 90, 100, 90, 10, rect), isTrue);
  });

  test('level data survives serialization with explicit provenance', () {
    final level = testLevel();
    final restored = LevelDefinition.fromJson(level.toJson());
    expect(restored.toJson(), level.toJson());
    expect(restored.pointAtDistance(200), const WorldPoint(320, 450));
    expect(restored.pointAtDistance(400), const WorldPoint(320, 250));
    expect(restored.pointAtDistance(1080), const WorldPoint(900, 150));
  });

  test('invalid routes, geometry and generated provenance are rejected', () {
    final data = testLevel().toJson();
    expect(
      () => LevelDefinition.fromJson({
        ...data,
        'path': [
          [0, 0],
          [10, 10],
        ],
      }),
      throwsFormatException,
    );
    expect(
      () => LevelDefinition.fromJson({...data, 'source': 'generated'}),
      throwsFormatException,
    );
    expect(
      () => LevelDefinition.fromJson({...data, 'pulseSpeed': 0}),
      throwsFormatException,
    );
    expect(
      () => LevelDefinition.fromJson({...data, 'schemaVersion': 99}),
      throwsFormatException,
    );
  });
}
