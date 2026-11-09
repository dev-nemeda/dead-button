import 'dart:math' as math;

import '../game/objects/geometry.dart';

enum LevelSource { authored, generated }

final class BarrierDefinition {
  const BarrierDefinition({
    required this.x,
    required this.width,
    required this.height,
    required this.minY,
    required this.maxY,
    required this.halfPeriodTicks,
  });

  final int x;
  final int width;
  final int height;
  final int minY;
  final int maxY;
  final int halfPeriodTicks;

  int centerAtTick(int tick) {
    final phase = tick % (halfPeriodTicks * 2);
    final position = phase <= halfPeriodTicks
        ? phase
        : halfPeriodTicks * 2 - phase;
    return minY + (maxY - minY) * position ~/ halfPeriodTicks;
  }

  WorldRect rectAtTick(int tick) => WorldRect(
    left: x - width / 2,
    top: centerAtTick(tick) - height / 2,
    width: width.toDouble(),
    height: height.toDouble(),
  );

  Map<String, Object?> toJson() => {
    'x': x,
    'width': width,
    'height': height,
    'minY': minY,
    'maxY': maxY,
    'halfPeriodTicks': halfPeriodTicks,
  };
}

/// Versioned authored/generated data. Generation itself is intentionally absent.
final class LevelDefinition {
  LevelDefinition._({
    required this.id,
    required this.title,
    required this.source,
    required this.width,
    required this.height,
    required this.pulseRadius,
    required this.pulseSpeed,
    required List<WorldPoint> path,
    required this.barrier,
    this.seed,
    this.generatorVersion,
  }) : path = List.unmodifiable(path);

  factory LevelDefinition.fromJson(Map<String, dynamic> json) {
    try {
      if (json['schemaVersion'] != 1) {
        throw const FormatException('Unsupported level schema.');
      }
      final rawPath = json['path'] as List<dynamic>;
      final path = rawPath.map((entry) {
        final xy = entry as List<dynamic>;
        if (xy.length != 2) throw const FormatException('Invalid point.');
        return WorldPoint(xy[0] as int, xy[1] as int);
      }).toList();
      final b = json['barrier'] as Map<String, dynamic>;
      final level = LevelDefinition._(
        id: json['id'] as String,
        title: json['title'] as String,
        source: LevelSource.values.byName(json['source'] as String),
        seed: json['seed'] as int?,
        generatorVersion: json['generatorVersion'] as String?,
        width: json['width'] as int,
        height: json['height'] as int,
        pulseRadius: json['pulseRadius'] as int,
        pulseSpeed: json['pulseSpeed'] as int,
        path: path,
        barrier: BarrierDefinition(
          x: b['x'] as int,
          width: b['width'] as int,
          height: b['height'] as int,
          minY: b['minY'] as int,
          maxY: b['maxY'] as int,
          halfPeriodTicks: b['halfPeriodTicks'] as int,
        ),
      );
      level._validate();
      return level;
    } on FormatException {
      rethrow;
    } on Object {
      throw const FormatException('Malformed level definition.');
    }
  }

  final String id;
  final String title;
  final LevelSource source;
  final int? seed;
  final String? generatorVersion;
  final int width;
  final int height;
  final int pulseRadius;
  final int pulseSpeed;
  final List<WorldPoint> path;
  final BarrierDefinition barrier;

  int get totalDistance {
    var distance = 0;
    for (var i = 1; i < path.length; i++) {
      distance += _length(path[i - 1], path[i]);
    }
    return distance;
  }

  int _length(WorldPoint a, WorldPoint b) =>
      (b.x - a.x).abs() + (b.y - a.y).abs();

  WorldPoint pointAtDistance(int distance) {
    var remaining = distance.clamp(0, totalDistance);
    for (var i = 1; i < path.length; i++) {
      final a = path[i - 1];
      final b = path[i];
      final length = _length(a, b);
      if (remaining <= length) {
        return WorldPoint(
          a.x + (b.x - a.x).sign * remaining,
          a.y + (b.y - a.y).sign * remaining,
        );
      }
      remaining -= length;
    }
    return path.last;
  }

  /// Intermediate corners matter for swept collision; never cut across a bend.
  List<({WorldPoint point, int distance})> travel(int from, int to) {
    final result = <({WorldPoint point, int distance})>[
      (point: pointAtDistance(from), distance: from),
    ];
    var distance = 0;
    for (var i = 1; i < path.length; i++) {
      distance += _length(path[i - 1], path[i]);
      if (distance > from && distance < to) {
        result.add((point: path[i], distance: distance));
      }
    }
    result.add((point: pointAtDistance(to), distance: to));
    return result;
  }

  void _validate() {
    if (id.isEmpty ||
        title.isEmpty ||
        width <= 0 ||
        height <= 0 ||
        pulseSpeed <= 0 ||
        pulseRadius <= 0 ||
        path.length < 2) {
      throw const FormatException('Invalid level dimensions or identity.');
    }
    if (source == LevelSource.generated &&
        (seed == null ||
            generatorVersion == null ||
            generatorVersion!.isEmpty)) {
      throw const FormatException('Generated levels require provenance.');
    }
    for (var i = 0; i < path.length; i++) {
      final p = path[i];
      if (p.x < pulseRadius ||
          p.x > width - pulseRadius ||
          p.y < pulseRadius ||
          p.y > height - pulseRadius) {
        throw const FormatException('PULSE path leaves the room.');
      }
      if (i > 0) {
        final previous = path[i - 1];
        if ((previous.x != p.x && previous.y != p.y) || previous == p) {
          throw const FormatException(
            'Path must have nonzero orthogonal legs.',
          );
        }
      }
    }
    final b = barrier;
    if (b.width <= 0 ||
        b.height <= 0 ||
        b.halfPeriodTicks <= 0 ||
        b.minY >= b.maxY ||
        b.x - b.width / 2 < 0 ||
        b.x + b.width / 2 > width ||
        b.minY - b.height / 2 < 0 ||
        b.maxY + b.height / 2 > height ||
        totalDistance < math.max(1, pulseSpeed)) {
      throw const FormatException('Invalid moving barrier.');
    }
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': 1,
    'id': id,
    'title': title,
    'source': source.name,
    'seed': seed,
    'generatorVersion': generatorVersion,
    'width': width,
    'height': height,
    'pulseRadius': pulseRadius,
    'pulseSpeed': pulseSpeed,
    'path': path.map((p) => [p.x, p.y]).toList(),
    'barrier': barrier.toJson(),
  };
}
