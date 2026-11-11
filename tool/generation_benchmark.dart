import 'dart:convert';
import 'dart:io';

import 'package:dead_button/generation/level_generator.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';

void main(List<String> args) {
  String? value(String flag) {
    final index = args.indexOf(flag);
    return index < 0 ? null : args[index + 1];
  }

  final count = int.parse(value('--count') ?? '1000');
  final output = value('--output') ?? 'build/reports/generation-benchmark.json';
  if (count < 1 || count > 100000) {
    throw ArgumentError('count must be1..100000');
  }
  const generator = LevelGenerator();
  final elapsed = Stopwatch()..start();
  final reasons = <String, int>{};
  final difficulties = <String, int>{
    for (final d in Difficulty.values) d.name: 0,
  };
  final patterns = <String, int>{};
  final durations = <int>[];
  final solverDurations = <int>[];
  final recent = <Map<String, dynamic>>[];
  var accepted = 0, validationFailures = 0, steps = 0, maxSteps = 0;
  for (var index = 0; index < count; index++) {
    final difficulty = Difficulty.values[index % 4];
    final result = generator.generate(
      seed: 0x47000000 + index,
      difficulty: difficulty,
      recent: recent,
    );
    final generationMicros = result.metrics['generationMicros'] as int? ?? 0;
    durations.add(generationMicros);
    solverDurations.add(result.metrics['solverMicros'] as int? ?? 0);
    final operations = result.metrics['simulationSteps'] as int? ?? 0;
    steps += operations;
    if (operations > maxSteps) maxSteps = operations;
    final challenge = result.level;
    if (challenge == null) {
      reasons.update(
        result.rejectionReason ?? 'unknown',
        (v) => v + 1,
        ifAbsent: () => 1,
      );
      continue;
    }
    var valid = true;
    // Independent complete-world validation of central and joint boundary runs.
    for (final delta in [-12, 0, 12]) {
      final sim = PulseSimulation(challenge.level)..start();
      for (final action in challenge.solution) {
        sim.schedule(
          ToolCommand(
            tick: action.tick + delta,
            tool: action.tool,
            targetId: action.targetId,
          ),
        );
      }
      final horizon =
          (challenge.level.totalDistance / challenge.level.pulseSpeed).ceil() +
          2;
      while (sim.state.status == SimulationStatus.running &&
          sim.state.tick < horizon) {
        sim.step();
      }
      valid &=
          sim.state.status == SimulationStatus.won &&
          sim.actionLog.every((o) => o.accepted);
    }
    if (!valid) {
      validationFailures++;
      continue;
    }
    accepted++;
    difficulties[difficulty.name] = difficulties[difficulty.name]! + 1;
    final strategy = (challenge.assessment['toolOrder'] as List).join('→');
    patterns.update(strategy, (v) => v + 1, ifAbsent: () => 1);
    recent.add(challenge.fingerprint);
    if (recent.length > 8) recent.removeAt(0);
  }
  durations.sort();
  solverDurations.sort();
  Map<String, Object> distribution(List<int> values) => {
    'min': values.first,
    'median': values[values.length ~/ 2],
    'p95': values[((values.length - 1) * .95).round()],
    'max': values.last,
    'sum': values.fold<int>(0, (a, b) => a + b),
  };
  final report = {
    'schemaVersion': 1,
    'generatorVersion': LevelGenerator.version,
    'candidateCount': count,
    'validatedLevels': accepted,
    'discardedLevels': count - accepted,
    'rejectionReasons': reasons,
    'validationFailures': validationFailures,
    'byDifficulty': difficulties,
    'generationMicros': distribution(durations),
    'solverMicros': distribution(solverDurations),
    'totalElapsedMicros': elapsed.elapsedMicroseconds,
    'simulationSteps': steps,
    'maxCandidateSimulationSteps': maxSteps,
    'recurringSolutionPatterns': patterns,
    'note':
        'Repeated tool-order patterns are reported honestly; they are not all distinct strategies.',
    'host': {
      'os': Platform.operatingSystem,
      'dart': Platform.version,
      'processors': Platform.numberOfProcessors,
      'androidDeviceMeasurement': false,
    },
  };
  final file = File(output)..parent.createSync(recursive: true);
  file.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(report)}\n',
  );
  stdout.writeln(jsonEncode(report));
  if (validationFailures > 0 || difficulties.values.any((v) => v == 0)) {
    exitCode = 1;
  }
}
