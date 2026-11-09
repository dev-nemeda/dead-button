import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/simulation/fixed_step_clock.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:flutter_test/flutter_test.dart';

LevelDefinition mechanicsLevel() => LevelDefinition.fromJson({
  'schemaVersion': 2,
  'id': 'tools',
  'number': 1,
  'chapter': 1,
  'title': 'Tools',
  'intro': '',
  'challenge': '',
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
    for (final entry in [('b1', 400), ('b2', 600)])
      {
        'id': entry.$1,
        'label': entry.$1,
        'axis': 'vertical',
        'fixed': entry.$2,
        'min': 200,
        'max': 400,
        'width': 28,
        'height': 100,
        'halfPeriodTicks': 100,
        'initialPhase': 0,
        'allowedTools': ['pause', 'rewind', 'reset'],
      },
  ],
  'tools': {'pause': 2, 'rewind': 2, 'reset': 2},
});

void runTicks(PulseSimulation s, int count) {
  for (var i = 0; i < count; i++) {
    s.step();
  }
}

void main() {
  test('mixed tools replay identically across30/60/120Hz and long frames', () {
    Map<String, Object?> play(List<double> frames) {
      final s = PulseSimulation(mechanicsLevel())
        ..start()
        ..schedule(
          const ToolCommand(tick: 20, tool: GameTool.pause, targetId: 'b1'),
        )
        ..schedule(
          const ToolCommand(tick: 150, tool: GameTool.rewind, targetId: 'b2'),
        )
        ..schedule(
          const ToolCommand(tick: 220, tool: GameTool.reset, targetId: 'b1'),
        );
      final clock = FixedStepClock();
      for (final dt in frames) {
        clock.advance(dt, s.step);
      }
      return s.exportSnapshot();
    }

    final baseline = play(List.filled(300, 1 / 60));
    expect(play(List.filled(150, 1 / 30)), baseline);
    expect(play(List.filled(600, 1 / 120)), baseline);
    expect(play([1.25, 0.75, 3]), baseline);
  });

  test('an exhausted budget and disallowed object tools remain unspent', () {
    final level = mechanicsLevel();
    final s = PulseSimulation(level)
      ..start()
      ..schedule(
        const ToolCommand(tick: 1, tool: GameTool.reset, targetId: 'b1'),
      )
      ..schedule(
        const ToolCommand(tick: 2, tool: GameTool.reset, targetId: 'b2'),
      )
      ..schedule(
        const ToolCommand(tick: 3, tool: GameTool.reset, targetId: 'b1'),
      );
    runTicks(s, 3);
    expect(s.actionLog.map((e) => e.accepted), [true, true, false]);
    expect(s.state.remainingUses[GameTool.reset], 0);
    expect(s.canApply(GameTool.reset, 'b2'), isFalse);
    final data = level.toJson();
    final objects = (data['objects']! as List<Map<String, Object?>>)
        .map(
          (o) => {
            ...o,
            'allowedTools': ['pause'],
          },
        )
        .toList();
    final restricted =
        PulseSimulation(LevelDefinition.fromJson({...data, 'objects': objects}))
          ..start()
          ..schedule(
            const ToolCommand(tick: 1, tool: GameTool.rewind, targetId: 'b1'),
          );
    restricted.step();
    expect(restricted.actionLog.single.accepted, isFalse);
    expect(restricted.state.remainingUses[GameTool.rewind], 2);
  });
  test('PAUSE freezes exactly180ticks and only the selected object', () {
    final s = PulseSimulation(mechanicsLevel())
      ..start()
      ..schedule(
        const ToolCommand(tick: 1, tool: GameTool.pause, targetId: 'b1'),
      );
    runTicks(s, 180);
    expect(s.state.objects['b1']!.motionTick, 0);
    expect(s.state.objects['b1']!.pauseTicks, 0);
    expect(s.state.objects['b2']!.motionTick, 180);
    expect(s.state.distance, 180);
    s.step();
    expect(s.state.objects['b1']!.motionTick, 1);
    expect(s.state.remainingUses[GameTool.pause], 1);
  });

  test(
    'REWIND restores actual recorded phase and direction, then continues',
    () {
      final level = mechanicsLevel();
      final s = PulseSimulation(level)..start();
      runTicks(s, 60);
      final earlier = s.state.objects['b1']!;
      runTicks(s, 120);
      expect(
        level.objects.first.directionAtTick(s.state.objects['b1']!.motionTick),
        -1,
      );
      s.schedule(
        const ToolCommand(tick: 181, tool: GameTool.rewind, targetId: 'b1'),
      );
      s.step();
      expect(s.state.objects['b1']!.motionTick, earlier.motionTick);
      expect(level.objects.first.directionAtTick(earlier.motionTick), 1);
      expect(s.state.objects['b2']!.motionTick, 181);
      expect(s.state.distance, 181);
      s.step();
      expect(s.state.objects['b1']!.motionTick, 61);
    },
  );

  test(
    'REWIND uses recorded history across RESET rather than subtracting time',
    () {
      final s = PulseSimulation(mechanicsLevel())
        ..start()
        ..schedule(
          const ToolCommand(tick: 100, tool: GameTool.reset, targetId: 'b1'),
        )
        ..schedule(
          const ToolCommand(tick: 181, tool: GameTool.rewind, targetId: 'b1'),
        );
      runTicks(s, 181);
      expect(s.state.objects['b1']!.motionTick, 60);
      expect(s.state.objects['b2']!.motionTick, 181);
    },
  );

  test('early REWIND uses the available history and RESET preserves PULSE', () {
    final s = PulseSimulation(mechanicsLevel())
      ..start()
      ..schedule(
        const ToolCommand(tick: 30, tool: GameTool.rewind, targetId: 'b1'),
      );
    runTicks(s, 30);
    expect(s.state.objects['b1']!.motionTick, 0);
    s.schedule(
      const ToolCommand(tick: 31, tool: GameTool.reset, targetId: 'b2'),
    );
    s.step();
    expect(s.state.objects['b2']!.motionTick, 0);
    expect(s.state.distance, 31);
  });

  test(
    'conflicts, missing targets, exhausted budgets never consume an extra tool',
    () {
      final s = PulseSimulation(mechanicsLevel())
        ..start()
        ..schedule(
          const ToolCommand(tick: 1, tool: GameTool.pause, targetId: 'b1'),
        )
        ..schedule(
          const ToolCommand(tick: 1, tool: GameTool.rewind, targetId: 'b1'),
        )
        ..schedule(
          const ToolCommand(tick: 2, tool: GameTool.reset, targetId: 'missing'),
        )
        ..schedule(
          const ToolCommand(tick: 3, tool: GameTool.reset, targetId: 'b1'),
        );
      runTicks(s, 3);
      expect(s.actionLog.map((e) => e.accepted), [true, false, false, false]);
      expect(s.state.remainingUses[GameTool.rewind], 2);
      expect(s.state.remainingUses[GameTool.reset], 2);
      expect(s.canApply(GameTool.pause, 'b1'), isFalse);
      expect(s.canApply(GameTool.rewind, 'b2'), isTrue);
    },
  );

  test('restored snapshots preserve object history and future commands', () {
    final level = mechanicsLevel();
    final a = PulseSimulation(level)
      ..start()
      ..schedule(
        const ToolCommand(tick: 100, tool: GameTool.reset, targetId: 'b1'),
      )
      ..schedule(
        const ToolCommand(tick: 181, tool: GameTool.rewind, targetId: 'b1'),
      );
    runTicks(a, 150);
    final b = PulseSimulation(level)..restoreSnapshot(a.exportSnapshot());
    runTicks(a, 50);
    runTicks(b, 50);
    expect(b.state.toJson(), a.state.toJson());
    expect(b.exportSnapshot(), a.exportSnapshot());
    expect(
      () => b.restoreSnapshot({'schemaVersion': 99}),
      throwsFormatException,
    );
  });
}
