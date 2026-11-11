import 'generated_level.dart';
import '../game/tools/tool_command.dart';
import '../levels/level_definition.dart';
import 'g1_solver.dart';
import 'g1_quality.dart';

export 'generated_level.dart';

/// Frozen g1 entry point: constructive mechanics, then bounded independent proof.
final class G1Generator {
  const G1Generator();
  static const version = 'g1';

  GenerationResult generate({
    required int seed,
    required Difficulty difficulty,
    GenerationLimits limits = const GenerationLimits(),
    List<Map<String, dynamic>> recent = const [],
  }) {
    if (seed < 0 || seed > 0xffffffff) {
      throw ArgumentError.value(seed, 'seed', 'Use an unsigned32-bit seed.');
    }
    final timer = Stopwatch()..start();
    final metrics = <String, dynamic>{};
    GenerationResult reject(String reason) => GenerationResult(
      rejectionReason: reason,
      metrics: {...metrics, 'generationMicros': timer.elapsedMicroseconds},
    );
    if (limits.maxSimulationSteps <= 0 || limits.maxTrials <= 0) {
      return reject('budgetExceeded');
    }
    try {
      final candidate = _candidate(seed, difficulty);
      final result = const LevelSolver().solve(candidate, limits: limits);
      metrics.addAll(result.metrics);
      if (result.status != SolverStatus.solved) {
        return reject(result.reason ?? result.status.name);
      }
      const quality = LevelQuality();
      final assessment = quality.assess(candidate, result);
      if (quality.difficulty(assessment) != difficulty) {
        return reject('difficultyMismatch');
      }
      final fingerprint = quality.fingerprint(candidate, result.solution);
      if (recent.any((f) => LevelSimilarity.score(f, fingerprint) >= .90)) {
        return reject('redundant');
      }
      final json = Map<String, dynamic>.from(candidate.toJson());
      json['solution'] = {
        'actions': result.solution.map((c) => c.toJson()).toList(),
        'maxTicks':
            (candidate.totalDistance + candidate.pulseSpeed - 1) ~/
                candidate.pulseSpeed +
            1,
        'toleranceTicks': result.toleranceTicks,
        'explanation':
            'Eine geprüfte Werkzeugfolge. Andere physikalisch gültige Lösungen bleiben erlaubt.',
      };
      final level = GeneratedLevel(
        level: LevelDefinition.fromJson(json),
        seed: seed,
        generatorVersion: version,
        difficulty: difficulty,
        solution: result.solution,
        assessment: {...assessment, 'proof': result.proof},
        configuration: {
          'generator': 'constructive-g1',
          'simulationHz': 60,
          'simulation': 'pulse-linear-and-capsule32-v1',
          'solver': 'one-action-per-object-grid-v1',
          'rewindTicks': 120,
          'pauseTicks': 180,
          'windowTicks': 12,
          'maxSimulationSteps': limits.maxSimulationSteps,
          'maxTrials': limits.maxTrials,
        },
        fingerprint: fingerprint,
      );
      return GenerationResult(
        level: level,
        metrics: {...metrics, 'generationMicros': timer.elapsedMicroseconds},
      );
    } on FormatException {
      return reject('invalidGeometry');
    }
  }

  LevelDefinition _candidate(int seed, Difficulty difficulty) {
    final rng = _Rng(seed);
    final variant = rng.next(12);
    final family = difficulty == Difficulty.expert
        ? 1 + rng.next(3)
        : difficulty == Difficulty.hard
        ? (rng.next(2) == 0 ? 0 : 3)
        : rng.next(4);
    final upper = 244 + rng.next(7) * 4;
    final lower = 716 + rng.next(7) * 4;
    final left = 64 + rng.next(5) * 4;
    final right = 640 + rng.next(5) * 4;
    final List<List<int>> path = switch (family) {
      0 => [
        [left, 864],
        [left, upper],
        [right, upper],
        [right, 96],
      ],
      1 => [
        [left, upper],
        [right, upper],
        [right, lower],
        [left, lower],
      ],
      2 => [
        [left, 180],
        [right, 180],
        [right, 500],
        [left, 500],
        [left, 820],
        [right, 820],
      ],
      _ => [
        [40, 940],
        [40, upper],
        [right, upper],
        [right, lower],
        [left + 20, lower],
      ],
    };
    final slots = <({int x, int y, int distance})>[];
    var distance = 0;
    for (var i = 1; i < path.length; i++) {
      final a = path[i - 1], b = path[i];
      if (a[1] == b[1]) {
        for (final fraction in [0.32, 0.68]) {
          final x = ((a[0] + (b[0] - a[0]) * fraction) / 4).round() * 4;
          slots.add((x: x, y: a[1], distance: distance + (x - a[0]).abs()));
        }
      }
      distance += (b[0] - a[0]).abs() + (b[1] - a[1]).abs();
    }
    final List<GameTool> ideas = switch (difficulty) {
      Difficulty.easy => [GameTool.pause],
      Difficulty.medium =>
        variant.isEven ? [GameTool.pause, GameTool.pause] : [GameTool.rewind],
      Difficulty.hard => [GameTool.reset, GameTool.rewind],
      Difficulty.expert => switch (variant % 3) {
        0 => [GameTool.pause, GameTool.reset, GameTool.rewind],
        1 => [GameTool.pause, GameTool.reset, GameTool.pause, GameTool.rewind],
        _ => [GameTool.pause, GameTool.pause, GameTool.rewind, GameTool.reset],
      },
    };
    final objects = <Map<String, dynamic>>[];
    for (var i = 0; i < ideas.length; i++) {
      final slotIndex = ideas.length == 1
          ? (ideas.single == GameTool.rewind
                ? slots.length - 1
                : rng.next(slots.length))
          : (i * (slots.length - 1) / (ideas.length - 1)).round();
      final slot = slots[slotIndex];
      final arrival = (slot.distance / 4).round();
      final dependent =
          difficulty == Difficulty.expert &&
          ideas[i] == GameTool.rewind &&
          arrival > 260;
      final activation = dependent ? arrival - 240 : 0;
      final movingTime = arrival - activation;
      final idea = ideas[i];
      final halfPeriod = idea == GameTool.reset
          ? movingTime * 2
          : idea == GameTool.rewind
          ? 180 + rng.next(4) * 12
          : 140 + rng.next(5) * 12;
      final rotating =
          slot.y >= 240 &&
          idea != GameTool.reset &&
          (difficulty == Difficulty.expert && idea == GameTool.rewind ||
              difficulty == Difficulty.hard && i == 1 && variant % 3 == 0 ||
              difficulty == Difficulty.medium &&
                  idea == GameTool.rewind &&
                  variant % 3 == 0);
      final offset = 120 + rng.next(4) * 4;
      objects.add({
        'id': 'g${i + 1}', 'label': String.fromCharCode(65 + i),
        'axis': 'vertical', 'fixed': slot.x,
        'min': rotating ? slot.y - 90 : slot.y - offset,
        'max': rotating ? slot.y - 90 : slot.y + offset,
        'width': rotating ? 18 : 24 + rng.next(4) * 4,
        'height': rotating ? 200 : 76 + rng.next(5) * 4,
        if (rotating) 'motion': 'rotation',
        'halfPeriodTicks': halfPeriod,
        'initialPhase': idea == GameTool.reset
            ? 0
            : (halfPeriod ~/ 2 - movingTime) % (halfPeriod * 2),
        'startAfterDistance': activation * 4,
        // Applicability describes capability, never an artificial puzzle lock.
        'allowedTools': GameTool.values.map((t) => t.name).toList(),
      });
    }
    return LevelDefinition.fromJson({
      'schemaVersion': 2,
      'id': 'g1-${difficulty.name}-$seed',
      'title': 'Raum ${seed.toRadixString(16).toUpperCase()}',
      'source': 'generated',
      'seed': seed,
      'generatorVersion': version,
      'number': 1,
      'chapter': 1,
      'intro':
          'Beobachte die Bewegung. Werkzeuge wirken auf das gewählte Objekt; PULSE folgt dem Weg.',
      'challenge': 'Plane die Werkzeugfolge und halte den Weg frei.',
      'width': 720,
      'height': 1000,
      'pulseRadius': 12,
      'pulseSpeed': 4,
      'path': path,
      'objects': objects,
      'tools': {
        for (final tool in GameTool.values)
          tool.name: ideas.where((t) => t == tool).length,
      },
    });
  }
}

/// Explicit frozen PRNG: platform SDK Random is not a content format.
final class _Rng {
  _Rng(int seed) : state = (seed ^ 0x9e3779b9) & 0xffffffff;
  int state;
  int next(int upper) {
    var x = state == 0 ? 0x6d2b79f5 : state;
    x = (x ^ (x << 13)) & 0xffffffff;
    x = (x ^ (x >>> 17)) & 0xffffffff;
    state = (x ^ (x << 5)) & 0xffffffff;
    return state % upper;
  }
}
