import 'dart:math' as math;

import '../game/tools/tool_command.dart';
import '../levels/level_definition.dart';
import 'generated_level.dart';
import 'g1_solver.dart';

final class LevelQuality {
  const LevelQuality();
  Map<String, dynamic> assess(LevelDefinition level, SolverResult result) {
    final tools = result.solution.map((c) => c.tool).toSet();
    final dependencies = level.objects
        .where((o) => o.startAfterDistance > 0)
        .length;
    final rotors = level.objects.where((o) => o.isRotating).length;
    final order = result.proof['orderConstraints'] as int? ?? 0;
    final score =
        result.minimumActions * 2 +
        (tools.length - 1) * 2 +
        (tools.contains(GameTool.rewind) ? 2 : 0) +
        (tools.contains(GameTool.reset) ? 1 : 0) +
        dependencies * 2 +
        rotors +
        (order > 0 ? 1 : 0) +
        (result.toleranceTicks <= 18 ? 1 : 0);
    return {
      'score': score,
      'minimumActions': result.minimumActions,
      'minimumProof': result.proof['minimumProof'],
      'toleranceTicks': result.toleranceTicks,
      'requiredToolTypes': tools.map((t) => t.name).toList()..sort(),
      'toolOrder': result.solution.map((c) => c.tool.name).toList(),
      'orderConstraints': order,
      'dependencies': dependencies,
      'rotatingObjects': rotors,
      'observation': tools.contains(GameTool.rewind)
          ? 'recorded-history'
          : tools.contains(GameTool.reset)
          ? 'initial-phase'
          : 'hold-open-phase',
      'ratingVersion': 'quality-g1',
    };
  }

  Difficulty difficulty(Map<String, dynamic> assessment) {
    final score = assessment['score'] as int;
    return score <= 3
        ? Difficulty.easy
        : score <= 8
        ? Difficulty.medium
        : score <= 13
        ? Difficulty.hard
        : Difficulty.expert;
  }

  Map<String, dynamic> fingerprint(
    LevelDefinition level,
    List<ToolCommand> commands,
  ) {
    final horizon = level.totalDistance / level.pulseSpeed;
    final route = <String>[];
    for (var i = 1; i < level.path.length; i++) {
      final a = level.path[i - 1], b = level.path[i];
      final length = (b.x - a.x).abs() + (b.y - a.y).abs();
      route.add(
        '${a.y == b.y ? 'H' : 'V'}${(length / level.totalDistance * 20).round()}',
      );
    }
    final order = commands.map((c) => c.tool.name).join('/');
    return {
      'route': route.join('/'),
      'count': level.objects.length,
      'motionKinds': [
        for (final o in level.objects)
          o.isRotating ? 'rotation' : 'linear-${o.axis.name}',
      ],
      'placement': [
        for (final o in level.objects)
          [
            (o.fixed / level.width * 16).round(),
            ((o.min + o.max) / 2 / level.height * 16).round(),
            (o.width / level.width * 16).round(),
            (o.height / level.height * 16).round(),
          ],
      ],
      'movement': [
        for (final o in level.objects)
          [
            (o.halfPeriodTicks * 2 / horizon * 8).round(),
            (o.initialPhase / (o.halfPeriodTicks * 2) * 16).round(),
            (o.startAfterDistance / level.totalDistance * 16).round(),
            ((o.max - o.min) / level.height * 16).round(),
          ],
      ],
      'strategy': order,
      'timing': [for (final c in commands) (c.tick / horizon * 20).round()],
    };
  }
}

/// Labels, colors, IDs and seeds are deliberately excluded from similarity.
final class LevelSimilarity {
  static double score(Map<String, dynamic> a, Map<String, dynamic> b) {
    bool valid(Map<String, dynamic> value) =>
        value['count'] is int &&
        value['route'] is String &&
        value['strategy'] is String &&
        value['motionKinds'] is List &&
        value['placement'] is List &&
        value['movement'] is List &&
        value['timing'] is List;
    if (!valid(a) || !valid(b) || a['count'] != b['count']) return 0;
    double numbers(List<Object?> x, List<Object?> y) {
      if (x.length != y.length || x.isEmpty) return 0;
      var sum = 0.0;
      for (var i = 0; i < x.length; i++) {
        if (x[i] is List && y[i] is List) {
          sum += numbers(x[i] as List<Object?>, y[i] as List<Object?>);
        } else if (x[i] is num && y[i] is num) {
          sum += math.max(0, 1 - ((x[i] as num) - (y[i] as num)).abs() / 8);
        } else {
          return 0;
        }
      }
      return sum / x.length;
    }

    final kindsA = a['motionKinds'] as List<Object?>;
    final kindsB = b['motionKinds'] as List<Object?>;
    final kindEquality =
        kindsA.length == kindsB.length &&
        kindsA.indexed.every((e) => e.$2 == kindsB[e.$1]);
    return ((a['route'] == b['route'] ? .20 : 0) +
            (a['strategy'] == b['strategy'] ? .20 : 0) +
            (kindEquality ? .20 : 0) +
            .15 *
                numbers(
                  a['placement'] as List<Object?>,
                  b['placement'] as List<Object?>,
                ) +
            .15 *
                numbers(
                  a['movement'] as List<Object?>,
                  b['movement'] as List<Object?>,
                ) +
            .10 *
                numbers(
                  a['timing'] as List<Object?>,
                  b['timing'] as List<Object?>,
                ))
        .clamp(0, 1);
  }
}
