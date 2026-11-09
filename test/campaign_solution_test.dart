import 'dart:convert';
import 'dart:io';

import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/levels/level_catalog.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:flutter_test/flutter_test.dart';

LevelCatalog _campaign() => LevelCatalog.fromJson(
  jsonDecode(File('assets/levels/campaign.json').readAsStringSync())
      as Map<String, dynamic>,
);

ToolCommand _at(ToolCommand command, int tick, {GameTool? tool}) => ToolCommand(
  tick: tick,
  tool: tool ?? command.tool,
  targetId: command.targetId,
  rewindTicks: command.rewindTicks,
);

PulseSimulation _run(LevelDefinition level, Iterable<ToolCommand> actions) {
  final simulation = PulseSimulation(level)..start();
  for (final action in actions) {
    simulation.schedule(action);
  }
  while (simulation.state.status == SimulationStatus.running &&
      simulation.state.tick < level.solution!.maxTicks) {
    simulation.step();
  }
  return simulation;
}

void _expectWin(
  LevelDefinition level,
  List<ToolCommand> actions, {
  required String reason,
}) {
  final simulation = _run(level, actions);
  expect(simulation.state.status, SimulationStatus.won, reason: reason);
  expect(simulation.state.pulse, level.path.last, reason: reason);
  expect(
    simulation.state.tick,
    (level.totalDistance + level.pulseSpeed - 1) ~/ level.pulseSpeed,
    reason: reason,
  );
  expect(simulation.actionLog, hasLength(actions.length), reason: reason);
  expect(
    simulation.actionLog.where((outcome) => !outcome.accepted),
    isEmpty,
    reason: '$reason: ${simulation.actionLog.map((o) => o.toJson()).toList()}',
  );
  for (final tool in GameTool.values) {
    final spent = actions.where((action) => action.tool == tool).length;
    expect(
      simulation.state.remainingUses[tool],
      level.tools[tool]! - spent,
      reason: reason,
    );
  }
}

void main() {
  final campaign = _campaign();

  test(
    '20 explicit rooms form four authored chapters with unique challenges',
    () {
      expect(campaign.levels, hasLength(20));
      expect(
        campaign.levels.map((level) => level.number),
        orderedEquals(List.generate(20, (i) => i + 1)),
      );
      expect(
        campaign.levels.map((level) => level.chapter),
        orderedEquals(List.generate(20, (i) => i ~/ 5 + 1)),
      );
      expect(campaign.levels.first.id, 'first_contact');
      expect(campaign.levels.last.id, 'level_20');
      expect(
        campaign.levels.map((level) => level.title).toSet(),
        hasLength(20),
      );
      expect(
        campaign.levels.map((level) => level.challenge).toSet(),
        hasLength(20),
      );
      final geometries = <String>{};
      for (final level in campaign.levels) {
        expect(campaign.byId(level.id), same(level));
        expect(level.source, LevelSource.authored);
        expect(level.seed, isNull);
        expect(level.generatorVersion, isNull);
        expect(level.width, 720);
        expect(level.height, 1000);
        expect(level.pulseRadius, 12);
        expect(level.pulseSpeed, 4);
        expect(level.intro.trim(), isNotEmpty);
        expect(level.challenge.trim(), isNotEmpty);
        expect(level.solution!.explanation.trim(), isNotEmpty);
        expect(level.solution!.toleranceTicks, greaterThanOrEqualTo(12));
        final json = level.toJson();
        geometries.add(
          jsonEncode({'path': json['path'], 'objects': json['objects']}),
        );
        for (final action in level.solution!.actions) {
          final target = level.objects.singleWhere(
            (o) => o.id == action.targetId,
          );
          expect(target.allowedTools, contains(action.tool));
          expect(action.tick, greaterThan(level.solution!.toleranceTicks));
        }
      }
      expect(geometries, hasLength(20));
      expect(campaign.byId('level_20').objects, hasLength(5));
      expect(campaign.byId('level_20').solution!.actions, hasLength(8));
      for (final level in campaign.levels.where(
        (level) => level.chapter == 4,
      )) {
        expect(level.objects.any((o) => o.startAfterDistance > 0), isTrue);
      }
    },
  );

  for (final level in campaign.levels) {
    group('${level.number}. ${level.title}', () {
      test('documented solution reaches the goal with accepted actions', () {
        _expectWin(level, level.solution!.actions, reason: level.id);
      });

      test('without intervention PULSE loses before the goal', () {
        final simulation = _run(level, const []);
        expect(simulation.state.status, SimulationStatus.lost);
        expect(simulation.state.distance, lessThan(level.totalDistance));
        expect(simulation.actionLog, isEmpty);
      });

      test('every documented action is needed', () {
        final actions = level.solution!.actions;
        for (var omitted = 0; omitted < actions.length; omitted++) {
          final remaining = [
            for (var i = 0; i < actions.length; i++)
              if (i != omitted) actions[i],
          ];
          expect(
            _run(level, remaining).state.status,
            SimulationStatus.lost,
            reason: '${level.id}: omitted action ${omitted + 1}',
          );
        }
      });

      test('each individual action has the full documented timing window', () {
        final actions = level.solution!.actions;
        final tolerance = level.solution!.toleranceTicks;
        for (var changed = 0; changed < actions.length; changed++) {
          for (var shift = -tolerance; shift <= tolerance; shift++) {
            final shifted = [
              for (var i = 0; i < actions.length; i++)
                _at(actions[i], actions[i].tick + (i == changed ? shift : 0)),
            ];
            _expectWin(
              level,
              shifted,
              reason: '${level.id}: action ${changed + 1}, shift $shift',
            );
          }
        }
      });

      test(
        'the whole solution can run early or late throughout the window',
        () {
          final tolerance = level.solution!.toleranceTicks;
          for (var shift = -tolerance; shift <= tolerance; shift++) {
            final shifted = [
              for (final action in level.solution!.actions)
                _at(action, action.tick + shift),
            ];
            _expectWin(
              level,
              shifted,
              reason: '${level.id}: all shifted $shift',
            );
          }
        },
      );

      test('independent early and late action boundaries can be combined', () {
        final actions = level.solution!.actions;
        final tolerance = level.solution!.toleranceTicks;
        for (var mask = 0; mask < 1 << actions.length; mask++) {
          final shifted = [
            for (var i = 0; i < actions.length; i++)
              _at(
                actions[i],
                actions[i].tick +
                    ((mask & (1 << i)) == 0 ? -tolerance : tolerance),
              ),
          ];
          _expectWin(
            level,
            shifted,
            reason: '${level.id}: boundary mask $mask',
          );
        }
      });
    });
  }

  test('level 12 needs RESET where the same-tick REWIND stays unsafe', () {
    final level = campaign.byId('level_12');
    final solution = level.solution!.actions.single;
    final simulation = _run(level, [
      _at(solution, solution.tick, tool: GameTool.rewind),
    ]);
    expect(simulation.actionLog.single.accepted, isTrue);
    expect(simulation.state.status, SimulationStatus.lost);
  });

  test('level 14 needs recorded history where the same-tick RESET blocks', () {
    final level = campaign.byId('level_14');
    final actions = [
      for (final action in level.solution!.actions)
        _at(
          action,
          action.tick,
          tool: action.targetId == 'b1' ? GameTool.reset : action.tool,
        ),
    ];
    final simulation = _run(level, actions);
    expect(simulation.actionLog.every((outcome) => outcome.accepted), isTrue);
    expect(simulation.state.status, SimulationStatus.lost);
  });

  test('level 18 REWIND restores the phase actually recorded during PAUSE', () {
    final level = campaign.byId('level_18');
    final simulation = PulseSimulation(level)..start();
    for (final action in level.solution!.actions) {
      simulation.schedule(action);
    }
    while (simulation.state.tick < 129) {
      simulation.step();
    }
    final recordedMotion = simulation.state.objects['b1']!.motionTick;
    expect(simulation.state.objects['b1']!.pauseTicks, greaterThan(0));
    while (simulation.state.tick < 249) {
      simulation.step();
    }
    final before = simulation.state;
    simulation.step();
    expect(simulation.actionLog.last.command.tool, GameTool.rewind);
    expect(simulation.actionLog.last.accepted, isTrue);
    expect(simulation.state.objects['b1']!.motionTick, recordedMotion);
    expect(
      recordedMotion,
      isNot((before.objects['b1']!.motionTick - 120).clamp(0, 100000)),
    );
    expect(simulation.state.distance, before.distance + level.pulseSpeed);
  });

  test(
    'level 19 PAUSE spans distance activation without moving its target',
    () {
      final level = campaign.byId('level_19');
      final simulation = PulseSimulation(level)..start();
      for (final action in level.solution!.actions) {
        simulation.schedule(action);
      }
      while (simulation.state.tick < 20) {
        simulation.step();
      }
      expect(simulation.state.objects['b2']!.activated, isFalse);
      expect(simulation.state.objects['b2']!.pauseTicks, 179);
      while (simulation.state.tick < 61) {
        simulation.step();
      }
      expect(simulation.state.objects['b2']!.activated, isTrue);
      expect(simulation.state.objects['b2']!.pauseTicks, greaterThan(0));
      expect(simulation.state.objects['b2']!.motionTick, 0);
    },
  );
}
