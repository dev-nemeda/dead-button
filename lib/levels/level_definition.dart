import '../game/objects/geometry.dart';
import '../game/tools/tool_command.dart';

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
    required List<ObjectDefinition> objects,
    required Map<GameTool, int> tools,
    this.number = 1,
    this.chapter = 1,
    this.intro = '',
    this.challenge = '',
    this.solution,
    this.seed,
    this.generatorVersion,
  }) : path = List.unmodifiable(path),
       objects = List.unmodifiable(objects),
       tools = Map.unmodifiable(tools);

  factory LevelDefinition.fromJson(Map<String, dynamic> json) {
    try {
      final version = json['schemaVersion'];
      if (version != 1 && version != 2) {
        throw const FormatException('Unsupported level schema.');
      }
      final rawPath = json['path'] as List<dynamic>;
      final path = rawPath.map((entry) {
        final xy = entry as List<dynamic>;
        if (xy.length != 2) throw const FormatException('Invalid point.');
        return WorldPoint(xy[0] as int, xy[1] as int);
      }).toList();
      final List<ObjectDefinition> objects;
      if (version == 1) {
        final b = json['barrier'] as Map<String, dynamic>;
        objects = [
          ObjectDefinition.fromJson({
            'id': 'b1',
            'label': 'A',
            'axis': 'vertical',
            'fixed': b['x'],
            'min': b['minY'],
            'max': b['maxY'],
            'width': b['width'],
            'height': b['height'],
            'halfPeriodTicks': b['halfPeriodTicks'],
            'allowedTools': ['pause', 'rewind', 'reset'],
          }),
        ];
      } else {
        objects = (json['objects'] as List<dynamic>)
            .map((e) => ObjectDefinition.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      if (objects.isEmpty) throw const FormatException('No objects.');
      final first = objects.first;
      final rawTools = version == 1
          ? <String, dynamic>{'pause': 2}
          : json['tools'] as Map<String, dynamic>;
      final level = LevelDefinition._(
        id: json['id'] as String,
        title: json['title'] as String,
        source: LevelSource.values.byName(json['source'] as String),
        seed: json['seed'] as int?,
        generatorVersion: json['generatorVersion'] as String?,
        number: json['number'] as int? ?? 1,
        chapter: json['chapter'] as int? ?? 1,
        intro: json['intro'] as String? ?? '',
        challenge: json['challenge'] as String? ?? '',
        width: json['width'] as int,
        height: json['height'] as int,
        pulseRadius: json['pulseRadius'] as int,
        pulseSpeed: json['pulseSpeed'] as int,
        path: path,
        objects: objects,
        tools: {
          for (final tool in GameTool.values)
            tool: rawTools[tool.name] as int? ?? 0,
        },
        solution: json['solution'] == null
            ? null
            : LevelSolution.fromJson(json['solution'] as Map<String, dynamic>),
        barrier: BarrierDefinition(
          x: first.fixed,
          width: first.width,
          height: first.height,
          minY: first.min,
          maxY: first.max,
          halfPeriodTicks: first.halfPeriodTicks,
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
  final List<ObjectDefinition> objects;
  final Map<GameTool, int> tools;
  final int number;
  final int chapter;
  final String intro;
  final String challenge;
  final LevelSolution? solution;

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
    if (objects.map((o) => o.id).toSet().length != objects.length ||
        tools.values.any((count) => count < 0) ||
        number < 1 ||
        chapter < 1) {
      throw const FormatException('Invalid object identities or budgets.');
    }
    for (final o in objects) {
      if (o.id.isEmpty ||
          o.label.isEmpty ||
          o.width <= 0 ||
          o.height <= 0 ||
          o.halfPeriodTicks <= 0 ||
          (o.motion != 'linear' && o.motion != 'rotation') ||
          (o.isRotating
              ? o.min != o.max || o.width > o.height
              : o.min >= o.max) ||
          o.initialPhase < 0 ||
          o.initialPhase >= o.halfPeriodTicks * 2 ||
          o.startAfterDistance < 0 ||
          o.startAfterDistance > totalDistance ||
          o.allowedTools.isEmpty) {
        throw const FormatException('Invalid moving object.');
      }
      if (o.isRotating) {
        final radius = o.height / 2;
        if (o.fixed - radius < 0 ||
            o.fixed + radius > width ||
            o.min - radius < 0 ||
            o.min + radius > height) {
          throw const FormatException('Object leaves the room.');
        }
        continue;
      }
      for (final tick in [
        0,
        o.halfPeriodTicks - o.initialPhase,
        o.halfPeriodTicks * 2 - o.initialPhase,
      ]) {
        final r = o.rectAtTick(tick);
        if (r.left < 0 || r.top < 0 || r.right > width || r.bottom > height) {
          throw const FormatException('Object leaves the room.');
        }
      }
    }
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': 2,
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
    'number': number,
    'chapter': chapter,
    'intro': intro,
    'challenge': challenge,
    'objects': objects.map((o) => o.toJson()).toList(),
    'tools': {for (final e in tools.entries) e.key.name: e.value},
    if (solution != null) 'solution': solution!.toJson(),
  };
}

enum MotionAxis { vertical, horizontal }

final class ObjectDefinition {
  ObjectDefinition.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      label = json['label'] as String,
      motion = json['motion'] as String? ?? 'linear',
      axis = MotionAxis.values.byName(json['axis'] as String),
      fixed = json['fixed'] as int,
      min = json['min'] as int,
      max = json['max'] as int,
      width = json['width'] as int,
      height = json['height'] as int,
      halfPeriodTicks = json['halfPeriodTicks'] as int,
      initialPhase = json['initialPhase'] as int? ?? 0,
      startAfterDistance = json['startAfterDistance'] as int? ?? 0,
      allowedTools = Set.unmodifiable(
        (json['allowedTools'] as List<dynamic>).map(
          (e) => GameTool.values.byName(e as String),
        ),
      );

  final String id, label, motion;
  final MotionAxis axis;
  final int fixed,
      min,
      max,
      width,
      height,
      halfPeriodTicks,
      initialPhase,
      startAfterDistance;
  final Set<GameTool> allowedTools;

  bool get isRotating => motion == 'rotation';

  /// Clockwise in the y-down world. Fixed vectors avoid platform trigonometry.
  /// The first direction points right; all components are scaled by 1024.
  static const rotationDirections = <WorldPoint>[
    WorldPoint(1024, 0),
    WorldPoint(1004, 200),
    WorldPoint(946, 392),
    WorldPoint(851, 569),
    WorldPoint(724, 724),
    WorldPoint(569, 851),
    WorldPoint(392, 946),
    WorldPoint(200, 1004),
    WorldPoint(0, 1024),
    WorldPoint(-200, 1004),
    WorldPoint(-392, 946),
    WorldPoint(-569, 851),
    WorldPoint(-724, 724),
    WorldPoint(-851, 569),
    WorldPoint(-946, 392),
    WorldPoint(-1004, 200),
    WorldPoint(-1024, 0),
    WorldPoint(-1004, -200),
    WorldPoint(-946, -392),
    WorldPoint(-851, -569),
    WorldPoint(-724, -724),
    WorldPoint(-569, -851),
    WorldPoint(-392, -946),
    WorldPoint(-200, -1004),
    WorldPoint(0, -1024),
    WorldPoint(200, -1004),
    WorldPoint(392, -946),
    WorldPoint(569, -851),
    WorldPoint(724, -724),
    WorldPoint(851, -569),
    WorldPoint(946, -392),
    WorldPoint(1004, -200),
  ];

  WorldPoint rotationVectorAtTick(int tick) =>
      rotationDirections[phaseAtTick(tick) * 32 ~/ (halfPeriodTicks * 2)];

  int phaseAtTick(int tick) => (initialPhase + tick) % (halfPeriodTicks * 2);
  int directionAtTick(int tick) =>
      isRotating || phaseAtTick(tick) < halfPeriodTicks ? 1 : -1;
  int centerAtTick(int tick) {
    final p = phaseAtTick(tick);
    final leg = p <= halfPeriodTicks ? p : halfPeriodTicks * 2 - p;
    return min + (max - min) * leg ~/ halfPeriodTicks;
  }

  WorldPoint positionAtTick(int tick) => isRotating
      ? WorldPoint(fixed, min)
      : axis == MotionAxis.vertical
      ? WorldPoint(fixed, centerAtTick(tick))
      : WorldPoint(centerAtTick(tick), fixed);
  WorldRect rectAtTick(int tick) {
    final p = positionAtTick(tick);
    if (isRotating) {
      final direction = rotationVectorAtTick(tick);
      // height is the entire capsule length, including its rounded end caps.
      final halfLine = (height - width) / 2;
      final halfWidth = direction.x.abs() * halfLine / 1024 + width / 2;
      final halfHeight = direction.y.abs() * halfLine / 1024 + width / 2;
      return WorldRect(
        left: p.x - halfWidth,
        top: p.y - halfHeight,
        width: halfWidth * 2,
        height: halfHeight * 2,
      );
    }
    return WorldRect(
      left: p.x - width / 2,
      top: p.y - height / 2,
      width: width.toDouble(),
      height: height.toDouble(),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    if (isRotating) 'motion': motion,
    'axis': axis.name,
    'fixed': fixed,
    'min': min,
    'max': max,
    'width': width,
    'height': height,
    'halfPeriodTicks': halfPeriodTicks,
    'initialPhase': initialPhase,
    'startAfterDistance': startAfterDistance,
    'allowedTools': allowedTools.map((e) => e.name).toList(),
  };
}

final class LevelSolution {
  LevelSolution.fromJson(Map<String, dynamic> json)
    : actions = List.unmodifiable(
        (json['actions'] as List<dynamic>).map(
          (e) => ToolCommand.fromJson(e as Map<String, dynamic>),
        ),
      ),
      maxTicks = json['maxTicks'] as int,
      toleranceTicks = json['toleranceTicks'] as int? ?? 12,
      explanation = json['explanation'] as String? ?? '';

  final List<ToolCommand> actions;
  final int maxTicks, toleranceTicks;
  final String explanation;
  Map<String, Object?> toJson() => {
    'actions': actions.map((e) => e.toJson()).toList(),
    'maxTicks': maxTicks,
    'toleranceTicks': toleranceTicks,
    'explanation': explanation,
  };
}
