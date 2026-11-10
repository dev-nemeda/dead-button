import '../game/simulation/pulse_simulation.dart';
import '../game/tools/tool_command.dart';
import '../levels/level_definition.dart';
import 'generated_level.dart';

enum SolverStatus { solved, noSolutionFound, budgetExceeded }

final class SolverResult {
  const SolverResult({
    required this.status,
    this.solution = const [],
    this.minimumActions = 0,
    this.toleranceTicks = 12,
    this.reason,
    required this.metrics,
    this.proof = const {},
  });
  final SolverStatus status;
  final List<ToolCommand> solution;
  final int minimumActions, toleranceTicks;
  final String? reason;
  final Map<String, dynamic> metrics, proof;
}

final class _Limit implements Exception {
  const _Limit();
}

/// Every trial uses PulseSimulation, including isolated-object projections.
/// This solver's finite one-action-per-object search is intentionally incomplete.
final class LevelSolver {
  const LevelSolver();

  SolverResult solve(
    LevelDefinition level, {
    GenerationLimits limits = const GenerationLimits(),
  }) {
    var steps = 0;
    var trials = 0;
    final timer = Stopwatch()..start();
    final horizon =
        (level.totalDistance + level.pulseSpeed - 1) ~/ level.pulseSpeed + 1;
    Map<String, dynamic> metrics() => {
      'simulationSteps': steps,
      'trials': trials,
      'solverMicros': timer.elapsedMicroseconds,
      'searchPolicy': 'one-action-per-object-grid-v1',
    };
    ({bool won, int tick}) run(
      LevelDefinition definition,
      List<ToolCommand> commands,
    ) {
      if (trials >= limits.maxTrials || steps >= limits.maxSimulationSteps) {
        throw const _Limit();
      }
      trials++;
      final simulation = PulseSimulation(definition)..start();
      for (final command in commands) {
        simulation.schedule(command);
      }
      while (simulation.state.status == SimulationStatus.running &&
          simulation.state.tick < horizon) {
        if (steps >= limits.maxSimulationSteps) throw const _Limit();
        steps++;
        simulation.step();
      }
      return (
        won: simulation.state.status == SimulationStatus.won,
        tick: simulation.state.tick,
      );
    }

    SolverResult fail(String reason) => SolverResult(
      status: SolverStatus.noSolutionFound,
      reason: reason,
      metrics: metrics(),
    );
    try {
      if (horizon > 1500 || level.objects.length > 8) {
        return fail('searchDomainLimit');
      }
      final projections = <String, LevelDefinition>{};
      final collisions = <String, int>{};
      for (final object in level.objects) {
        final json = Map<String, dynamic>.from(level.toJson())
          ..remove('solution');
        json['objects'] = [object.toJson()];
        final projection = LevelDefinition.fromJson(json);
        projections[object.id] = projection;
        final baseline = run(projection, const []);
        if (baseline.won) return fail('trivialObject');
        collisions[object.id] = baseline.tick;
      }
      final cache = <String, bool>{};
      bool wins(String id, GameTool tool, int tick) {
        if (tick < 1) return false;
        final key = '$id/${tool.name}/$tick';
        return cache.putIfAbsent(
          key,
          () => run(projections[id]!, [
            ToolCommand(tick: tick, tool: tool, targetId: id),
          ]).won,
        );
      }

      final options = <String, ToolCommand?>{};
      ToolCommand? option(ObjectDefinition object, GameTool tool) {
        final key = '${object.id}/${tool.name}';
        if (options.containsKey(key)) return options[key];
        final collision = collisions[object.id]!;
        final first = (collision - 156).clamp(13, collision);
        for (var tick = first; tick < collision - 12; tick += 12) {
          if (!wins(object.id, tool, tick)) continue;
          var fair = true;
          // Check every integer input tick, not just the endpoints.
          for (var shift = -12; shift <= 12; shift++) {
            if (!wins(object.id, tool, tick + shift)) {
              fair = false;
              break;
            }
          }
          if (fair) {
            return options[key] = ToolCommand(
              tick: tick,
              tool: tool,
              targetId: object.id,
            );
          }
        }
        return options[key] = null;
      }

      final chosen = <ToolCommand>[];
      final uses = {...level.tools};
      bool assign(int index) {
        if (index == level.objects.length) return true;
        final object = level.objects[index];
        for (final tool in GameTool.values) {
          if (uses[tool]! <= 0 || !object.allowedTools.contains(tool)) continue;
          final command = option(object, tool);
          if (command == null) continue;
          uses[tool] = uses[tool]! - 1;
          chosen.add(command);
          if (assign(index + 1)) return true;
          chosen.removeLast();
          uses[tool] = uses[tool]! + 1;
        }
        return false;
      }

      if (!assign(0)) return fail('noSolutionInSearchDomain');
      chosen.sort(
        (a, b) => a.tick != b.tick
            ? a.tick.compareTo(b.tick)
            : a.targetId.compareTo(b.targetId),
      );
      if (!run(level, chosen).won) return fail('combinedValidationFailed');
      for (final shift in [-12, 12]) {
        final shifted = [
          for (final c in chosen)
            ToolCommand(
              tick: c.tick + shift,
              tool: c.tool,
              targetId: c.targetId,
            ),
        ];
        if (!run(level, shifted).won) return fail('combinedWindowFailed');
      }
      var orderConstraints = 0;
      for (var i = 1; i < chosen.length; i++) {
        final swapped = [...chosen];
        final a = chosen[i - 1], b = chosen[i];
        swapped[i - 1] = ToolCommand(
          tick: b.tick,
          tool: a.tool,
          targetId: a.targetId,
        );
        swapped[i] = ToolCommand(
          tick: a.tick,
          tool: b.tool,
          targetId: b.targetId,
        );
        if (!run(level, swapped).won) orderConstraints++;
      }
      return SolverResult(
        status: SolverStatus.solved,
        solution: List.unmodifiable(chosen),
        minimumActions: level.objects.length,
        metrics: metrics(),
        proof: {
          'minimumProof': 'independent-obstacle-collision',
          'unassistedCollisions': collisions,
          'orderConstraints': orderConstraints,
          'windowProof': 'all-single-object-ticks-plus-independent-composition',
        },
      );
    } on _Limit {
      return SolverResult(
        status: SolverStatus.budgetExceeded,
        reason: 'budgetExceeded',
        metrics: metrics(),
      );
    }
  }
}
