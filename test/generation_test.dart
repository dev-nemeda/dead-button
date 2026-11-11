import 'dart:convert';

import 'package:dead_button/generation/level_generator.dart';
import 'package:dead_button/generation/quality.dart';
import 'package:dead_button/game/simulation/pulse_simulation.dart';
import 'package:dead_button/game/tools/tool_command.dart';
import 'package:flutter_test/flutter_test.dart';

GeneratedLevel findExample(Difficulty difficulty) {
  for (var seed = 1; seed <= 100; seed++) {
    final result = const LevelGenerator().generate(
      seed: seed,
      difficulty: difficulty,
    );
    if (result.level != null) return result.level!;
  }
  throw StateError('No validated example of ${difficulty.name}');
}

void main() {
  for (final difficulty in Difficulty.values) {
    test(
      '${difficulty.name} is reproducible with an actual minimum-action solution',
      () {
        final first = findExample(difficulty);
        final second = const LevelGenerator()
            .generate(seed: first.seed, difficulty: difficulty)
            .level!;
        expect(jsonEncode(second.toJson()), jsonEncode(first.toJson()));
        expect(first.difficulty, difficulty);
        expect(first.assessment['minimumActions'], first.solution.length);
        expect(
          first.assessment['minimumProof'],
          'independent-obstacle-collision',
        );
        expect(first.assessment['toleranceTicks'], greaterThanOrEqualTo(12));
        expect(first.configuration['simulationHz'], 60);
        final simulation = PulseSimulation(first.level)..start();
        for (final command in first.solution) {
          simulation.schedule(command);
        }
        while (simulation.state.status == SimulationStatus.running) {
          simulation.step();
        }
        expect(simulation.state.status, SimulationStatus.won);
        expect(simulation.actionLog.every((o) => o.accepted), isTrue);
        expect(
          first.level.objects.every(
            (o) => o.allowedTools.containsAll(GameTool.values),
          ),
          isTrue,
          reason:
              'Wrong tools remain usable; physical outcome and budgets define the puzzle.',
        );
      },
    );
  }

  test(
    'different seeds yield mechanical variation and repeated fingerprints are rejected',
    () {
      final first = findExample(Difficulty.easy);
      final encoded = <String>{};
      for (var seed = 1; seed <= 30; seed++) {
        final result = const LevelGenerator().generate(
          seed: seed,
          difficulty: Difficulty.easy,
        );
        if (result.level case final level?) {
          encoded.add(jsonEncode(level.fingerprint));
        }
      }
      expect(encoded.length, greaterThan(5));
      final repeat = const LevelGenerator().generate(
        seed: first.seed,
        difficulty: first.difficulty,
        recent: [first.fingerprint],
      );
      expect(repeat.level, isNull);
      expect(repeat.rejectionReason, 'redundant');
      expect(LevelSimilarity.score(first.fingerprint, first.fingerprint), 1);
    },
  );

  test('zero operations cannot release an unproved candidate', () {
    final result = const LevelGenerator().generate(
      seed: 12,
      difficulty: Difficulty.expert,
      limits: const GenerationLimits(maxSimulationSteps: 0),
    );
    expect(result.level, isNull);
    expect(result.rejectionReason, 'budgetExceeded');
  });

  test(
    'expert variety includes different planning structures, not just more gates',
    () {
      final counts = <int>{};
      for (var seed = 1; seed <= 40; seed++) {
        final level = const LevelGenerator()
            .generate(seed: seed, difficulty: Difficulty.expert)
            .level;
        if (level != null) counts.add(level.level.objects.length);
      }
      expect(counts, containsAll([3, 4]));
    },
  );

  test(
    'published provenance records the actual configured operation bound',
    () {
      final first = findExample(Difficulty.easy);
      final result = const LevelGenerator().generate(
        seed: first.seed,
        difficulty: first.difficulty,
        limits: const GenerationLimits(maxSimulationSteps: 120000),
      );
      expect(result.level!.configuration['maxSimulationSteps'], 120000);
    },
  );

  test(
    'rotation is a mechanical difference and corrupt history cannot break comparison',
    () {
      final a = <String, dynamic>{
        'count': 1,
        'route': 'H10/V10',
        'strategy': 'pause',
        'motionKinds': ['linear-vertical'],
        'placement': [
          [8, 8, 1, 3],
        ],
        'movement': [
          [8, 8, 0, 4],
        ],
        'timing': [10],
      };
      expect(
        LevelSimilarity.score(a, {
          ...a,
          'motionKinds': ['rotation'],
        }),
        lessThan(.90),
      );
      expect(LevelSimilarity.score({'count': 1}, a), 0);
    },
  );

  test('version selection never silently substitutes a new algorithm', () {
    final archived = const LevelGenerator.forVersion(
      'g1',
    ).generate(seed: 1, difficulty: Difficulty.easy);
    final current = const LevelGenerator().generate(
      seed: 1,
      difficulty: Difficulty.easy,
    );
    expect(archived.level?.toJson(), current.level?.toJson());
    final unknown = const LevelGenerator.forVersion(
      'g99',
    ).generate(seed: 1, difficulty: Difficulty.easy);
    expect(unknown.level, isNull);
    expect(unknown.rejectionReason, 'unsupportedGeneratorVersion');
  });
}
