import 'dart:convert';
import 'dart:io';

import 'package:dead_button/generation/generated_level.dart';
import 'package:dead_button/generation/level_solver.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:dead_button/levels/level_definition.dart';
import 'package:flutter_test/flutter_test.dart';

LevelDefinition firstRoom() {
  final json =
      jsonDecode(File('assets/levels/campaign.json').readAsStringSync())
          as Map<String, dynamic>;
  final level = Map<String, dynamic>.from((json['levels'] as List).first as Map)
    ..remove('solution');
  return LevelDefinition.fromJson(level);
}

void main() {
  test('solver discovers a fair solution without reading authored actions', () {
    final level = firstRoom();
    final result = const LevelSolver().solve(level);
    expect(result.status, SolverStatus.solved);
    expect(result.minimumActions, 1);
    expect(result.solution, hasLength(1));
    expect(result.toleranceTicks, greaterThanOrEqualTo(12));
    for (var delta = -12; delta <= 12; delta++) {
      final action = result.solution.single;
      final simulation = PulseSimulation(level)..start();
      simulation.schedule(
        ToolCommand(
          tick: action.tick + delta,
          tool: action.tool,
          targetId: action.targetId,
        ),
      );
      for (
        var tick = 0;
        tick <= level.totalDistance ~/ level.pulseSpeed + 2;
        tick++
      ) {
        simulation.step();
      }
      expect(simulation.state.status, SimulationStatus.won, reason: '$delta');
      expect(simulation.actionLog.single.accepted, isTrue);
    }
  });

  test(
    'exhausted search is reported as a budget, never an impossibility proof',
    () {
      final result = const LevelSolver().solve(
        firstRoom(),
        limits: const GenerationLimits(maxSimulationSteps: 0),
      );
      expect(result.status, SolverStatus.budgetExceeded);
      expect(result.solution, isEmpty);
      expect(result.metrics['simulationSteps'], 0);
    },
  );

  test('a clear path is rejected as trivial rather than called a puzzle', () {
    final json = firstRoom().toJson();
    json['path'] = [
      [40, 820],
      [40, 180],
    ];
    final result = const LevelSolver().solve(LevelDefinition.fromJson(json));
    expect(result.status, SolverStatus.noSolutionFound);
    expect(result.reason, 'trivialObject');
  });
}
