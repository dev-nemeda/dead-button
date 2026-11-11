import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import '../../levels/level_definition.dart';
import '../objects/geometry.dart';
import '../tools/tool_command.dart';

enum SimulationStatus { ready, running, won, lost }

final class ObjectState {
  const ObjectState({
    this.motionTick = 0,
    this.pauseTicks = 0,
    this.activated = true,
    this.lastTool,
    this.lastToolTick = -1,
  });
  final int motionTick, pauseTicks, lastToolTick;
  final bool activated;
  final GameTool? lastTool;
  ObjectState copyWith({
    int? motionTick,
    int? pauseTicks,
    bool? activated,
    GameTool? lastTool,
    int? lastToolTick,
  }) => ObjectState(
    motionTick: motionTick ?? this.motionTick,
    pauseTicks: pauseTicks ?? this.pauseTicks,
    activated: activated ?? this.activated,
    lastTool: lastTool ?? this.lastTool,
    lastToolTick: lastToolTick ?? this.lastToolTick,
  );
  Map<String, Object?> toJson() => {
    'motionTick': motionTick,
    'pauseTicks': pauseTicks,
    'activated': activated,
    'lastTool': lastTool?.name,
    'lastToolTick': lastToolTick,
  };
  factory ObjectState.fromJson(Map<String, dynamic> json) => ObjectState(
    motionTick: json['motionTick'] as int,
    pauseTicks: json['pauseTicks'] as int,
    activated: json['activated'] as bool,
    lastTool: json['lastTool'] == null
        ? null
        : GameTool.values.byName(json['lastTool'] as String),
    lastToolTick: json['lastToolTick'] as int,
  );
}

final class SimulationState {
  SimulationState({
    required this.status,
    required this.tick,
    required this.distance,
    required this.pulse,
    required Map<String, ObjectState> objects,
    required Map<GameTool, int> remainingUses,
  }) : objects = Map.unmodifiable(objects),
       remainingUses = Map.unmodifiable(remainingUses);
  final SimulationStatus status;
  final int tick, distance;
  final WorldPoint pulse;
  final Map<String, ObjectState> objects;
  final Map<GameTool, int> remainingUses;
  int get barrierTick => objects.values.first.motionTick;
  bool get barrierFrozen => objects.values.first.pauseTicks > 0;
  Map<String, Object?> toJson() => {
    'status': status.name,
    'tick': tick,
    'distance': distance,
    'pulse': [pulse.x, pulse.y],
    'objects': {for (final e in objects.entries) e.key: e.value.toJson()},
    'remainingUses': {
      for (final e in remainingUses.entries) e.key.name: e.value,
    },
  };
}

final class ToolOutcome {
  const ToolOutcome(this.command, this.accepted, this.reason);
  final ToolCommand command;
  final bool accepted;
  final String? reason;
  Map<String, Object?> toJson() => {
    ...command.toJson(),
    'accepted': accepted,
    'reason': reason,
  };
}

final class _Recorded {
  const _Recorded(this.tick, this.motionTick, this.activated);
  final int tick, motionTick;
  final bool activated;
  Map<String, Object?> toJson() => {
    'tick': tick,
    'motionTick': motionTick,
    'activated': activated,
  };
}

/// Deterministic rules only: no Flutter, Flame, IO, random numbers, or wall clock.
final class PulseSimulation {
  PulseSimulation(this.level) {
    reset();
  }
  final LevelDefinition level;
  late SimulationState _state;
  final Map<int, List<ToolCommand>> _commands = {};
  final Map<String, ListQueue<_Recorded>> _history = {};
  final List<ToolOutcome> _actionLog = [];
  SimulationState get state => _state;
  List<ToolOutcome> get actionLog => List.unmodifiable(_actionLog);

  int get _signature {
    var value = 17;
    for (final unit in jsonEncode(level.toJson()).codeUnits) {
      value = (value * 31 + unit) % 2147483647;
    }
    return value;
  }

  void reset() {
    _commands.clear();
    _history.clear();
    _actionLog.clear();
    final objects = {
      for (final o in level.objects)
        o.id: ObjectState(activated: o.startAfterDistance == 0),
    };
    for (final o in objects.entries) {
      _history[o.key] = ListQueue.of([_Recorded(0, 0, o.value.activated)]);
    }
    _state = SimulationState(
      status: SimulationStatus.ready,
      tick: 0,
      distance: 0,
      pulse: level.path.first,
      objects: objects,
      remainingUses: level.tools,
    );
  }

  void start() {
    if (state.status != SimulationStatus.ready) return;
    _state = SimulationState(
      status: SimulationStatus.running,
      tick: 0,
      distance: 0,
      pulse: level.path.first,
      objects: state.objects,
      remainingUses: state.remainingUses,
    );
  }

  void schedule(ToolCommand command) {
    if (command.tick <= state.tick ||
        command.rewindTicks < 1 ||
        command.rewindTicks > 120) {
      throw ArgumentError(
        'Commands need a future tick and rewind duration1..120.',
      );
    }
    (_commands[command.tick] ??= []).add(command);
  }

  int availableUses(GameTool tool) =>
      state.remainingUses[tool]! -
      (_commands[state.tick + 1] ?? const <ToolCommand>[])
          .where((c) => c.tool == tool)
          .length;

  String? rejectionFor(
    GameTool tool,
    String targetId, {
    bool includePending = true,
  }) {
    if (state.status != SimulationStatus.running) return 'Lauf zuerst starten.';
    final target = state.objects[targetId];
    if (target == null) return 'Kein geeignetes Objekt.';
    final definition = level.objects.firstWhere((o) => o.id == targetId);
    if (!definition.allowedTools.contains(tool)) {
      return 'Dieses Werkzeug passt hier nicht.';
    }
    if (target.pauseTicks > 0) return 'Objekt ist bereits eingefroren.';
    if ((includePending ? availableUses(tool) : state.remainingUses[tool]!) <=
        0) {
      return 'Werkzeug aufgebraucht.';
    }
    if (includePending &&
        (_commands[state.tick + 1] ?? const <ToolCommand>[]).any(
          (c) => c.targetId == targetId,
        )) {
      return 'Aktion ist bereits vorgemerkt.';
    }
    return null;
  }

  bool canApply(GameTool tool, String targetId) =>
      rejectionFor(tool, targetId) == null;

  void step() {
    final before = state;
    if (before.status != SimulationStatus.running) return;
    final tick = before.tick + 1;
    final objects = {...before.objects};
    final budgets = {...before.remainingUses};
    final changed = <String>{};
    final skipMovement = <String>{};
    for (final command in _commands.remove(tick) ?? const <ToolCommand>[]) {
      final target = objects[command.targetId];
      final definition = level.objects
          .where((o) => o.id == command.targetId)
          .firstOrNull;
      final reason = target == null || definition == null
          ? 'Kein geeignetes Objekt.'
          : !definition.allowedTools.contains(command.tool)
          ? 'Ungeeignetes Werkzeug.'
          : target.pauseTicks > 0 || changed.contains(command.targetId)
          ? 'Widersprüchlicher Effekt.'
          : budgets[command.tool]! <= 0
          ? 'Werkzeug aufgebraucht.'
          : null;
      if (reason != null) {
        _actionLog.add(ToolOutcome(command, false, reason));
        continue;
      }
      final current = target!;
      ObjectState restored;
      switch (command.tool) {
        case GameTool.pause:
          restored = current.copyWith(pauseTicks: 180);
        case GameTool.reset:
          restored = ObjectState(
            activated: definition!.startAfterDistance == 0,
          );
          skipMovement.add(command.targetId);
        case GameTool.rewind:
          final history = _history[command.targetId]!;
          final targetTick = math.max(
            history.first.tick,
            before.tick - command.rewindTicks,
          );
          final recorded = history.lastWhere((e) => e.tick <= targetTick);
          restored = ObjectState(
            motionTick: recorded.motionTick,
            activated: recorded.activated,
          );
          skipMovement.add(command.targetId);
      }
      objects[command.targetId] = restored.copyWith(
        lastTool: command.tool,
        lastToolTick: tick,
      );
      changed.add(command.targetId);
      budgets[command.tool] = budgets[command.tool]! - 1;
      _actionLog.add(ToolOutcome(command, true, null));
    }
    final distance = math.min(
      before.distance + level.pulseSpeed,
      level.totalDistance,
    );
    final travel = level.travel(before.distance, distance);
    var hit = false;
    for (final definition in level.objects) {
      final old =
          objects[definition
              .id]!; // post-command position: teleports are not sweeps
      final active =
          old.activated || before.distance >= definition.startAfterDistance;
      final movement =
          active && old.pauseTicks == 0 && !skipMovement.contains(definition.id)
          ? 1
          : 0;
      final next = old.copyWith(
        motionTick: old.motionTick + movement,
        activated: active,
        pauseTicks: math.max(0, old.pauseTicks - 1),
      );
      if (definition.isRotating) {
        hit =
            _rotorHitsTravel(
              definition,
              old.motionTick,
              next.motionTick,
              travel,
            ) ||
            hit;
      } else {
        final a = definition.positionAtTick(old.motionTick);
        final b = definition.positionAtTick(next.motionTick);
        final rect = WorldRect(
          left: -definition.width / 2,
          top: -definition.height / 2,
          width: definition.width.toDouble(),
          height: definition.height.toDouble(),
        );
        for (var i = 1; i < travel.length; i++) {
          final p = travel[i - 1];
          final q = travel[i];
          final t1 = (p.distance - before.distance) / level.pulseSpeed;
          final t2 = (q.distance - before.distance) / level.pulseSpeed;
          if (sweptCircleHitsRect(
            p.point.x - (a.x + (b.x - a.x) * t1),
            p.point.y - (a.y + (b.y - a.y) * t1),
            q.point.x - (a.x + (b.x - a.x) * t2),
            q.point.y - (a.y + (b.y - a.y) * t2),
            level.pulseRadius.toDouble(),
            rect,
          )) {
            hit = true;
            break;
          }
        }
      }
      objects[definition.id] = next;
      final history = _history[definition.id]!;
      history.add(_Recorded(tick, next.motionTick, next.activated));
      while (history.length > 121) {
        history.removeFirst();
      }
    }
    _state = SimulationState(
      status: hit
          ? SimulationStatus.lost
          : distance == level.totalDistance
          ? SimulationStatus.won
          : SimulationStatus.running,
      tick: tick,
      distance: distance,
      pulse: level.pointAtDistance(distance),
      objects: objects,
      remainingUses: budgets,
    );
  }

  bool _rotorHitsTravel(
    ObjectDefinition definition,
    int oldTick,
    int nextTick,
    List<({WorldPoint point, int distance})> travel,
  ) {
    final cycle = definition.halfPeriodTicks * 2;
    final phase = definition.phaseAtTick(oldTick);
    final first = phase * 32 ~/ cycle;
    // Keep the end unwrapped so the last-to-first sector is also swept.
    final last = (phase + nextTick - oldTick) * 32 ~/ cycle;
    final count = math.max(1, last - first);
    for (var sector = 0; sector < count; sector++) {
      final from = ObjectDefinition.rotationDirections[(first + sector) % 32];
      final to = first == last
          ? from
          : ObjectDefinition.rotationDirections[(first + sector + 1) % 32];
      for (var i = 1; i < travel.length; i++) {
        final p = travel[i - 1].point;
        final q = travel[i].point;
        if (sweptCircleHitsRotatingCapsule(
          p.x.toDouble(),
          p.y.toDouble(),
          q.x.toDouble(),
          q.y.toDouble(),
          level.pulseRadius.toDouble(),
          center: definition.positionAtTick(oldTick),
          fromDirection: from,
          toDirection: to,
          length: definition.height,
          thickness: definition.width,
        )) {
          return true;
        }
      }
    }
    return false;
  }

  Map<String, Object?> exportSnapshot() => {
    'schemaVersion': 1,
    'levelId': level.id,
    'signature': _signature,
    ...state.toJson(),
    'history': {
      for (final e in _history.entries)
        e.key: e.value.map((r) => r.toJson()).toList(),
    },
    'commands': _commands.values
        .expand((c) => c)
        .map((c) => c.toJson())
        .toList(),
    'actionLog': _actionLog.map((o) => o.toJson()).toList(),
  };

  /// Validate transactionally; incompatible/corrupt runs never partially replace a live run.
  void restoreSnapshot(Map<String, dynamic> json) {
    try {
      if (json['schemaVersion'] != 1 ||
          json['levelId'] != level.id ||
          json['signature'] != _signature) {
        throw const FormatException('Incompatible run.');
      }
      final tick = json['tick'] as int;
      final distance = json['distance'] as int;
      final status = SimulationStatus.values.byName(json['status'] as String);
      if (tick < 0 ||
          distance < 0 ||
          distance != math.min(tick * level.pulseSpeed, level.totalDistance) ||
          (status == SimulationStatus.ready && tick != 0) ||
          (status == SimulationStatus.won && distance != level.totalDistance) ||
          (status == SimulationStatus.running &&
              distance >= level.totalDistance)) {
        throw const FormatException('Invalid time/distance.');
      }
      final rawObjects = json['objects'] as Map<String, dynamic>;
      if (rawObjects.length != level.objects.length) {
        throw const FormatException('Invalid object count.');
      }
      final objects = <String, ObjectState>{};
      final histories = <String, ListQueue<_Recorded>>{};
      final rawHistory = json['history'] as Map<String, dynamic>;
      for (final definition in level.objects) {
        final o = ObjectState.fromJson(
          rawObjects[definition.id] as Map<String, dynamic>,
        );
        if (o.motionTick < 0 ||
            o.pauseTicks < 0 ||
            o.pauseTicks > 180 ||
            o.lastToolTick > tick) {
          throw const FormatException('Invalid object state.');
        }
        objects[definition.id] = o;
        final history = (rawHistory[definition.id] as List<dynamic>).map((e) {
          final record = e as Map<String, dynamic>;
          return _Recorded(
            record['tick'] as int,
            record['motionTick'] as int,
            record['activated'] as bool,
          );
        }).toList();
        if (history.isEmpty ||
            history.length > 121 ||
            history.last.tick != tick ||
            history.last.motionTick != o.motionTick ||
            history.last.activated != o.activated ||
            history.first.tick != math.max(0, tick - 120)) {
          throw const FormatException('Invalid history.');
        }
        for (var i = 0; i < history.length; i++) {
          if (history[i].motionTick < 0 ||
              history[i].tick != history.first.tick + i) {
            throw const FormatException('Invalid history order.');
          }
        }
        histories[definition.id] = ListQueue.of(history);
      }
      final rawBudgets = json['remainingUses'] as Map<String, dynamic>;
      final budgets = {
        for (final tool in GameTool.values) tool: rawBudgets[tool.name] as int,
      };
      if (budgets.entries.any(
        (e) => e.value < 0 || e.value > level.tools[e.key]!,
      )) {
        throw const FormatException('Invalid budgets.');
      }
      final commands = <int, List<ToolCommand>>{};
      for (final raw in json['commands'] as List<dynamic>) {
        final command = ToolCommand.fromJson(raw as Map<String, dynamic>);
        if (command.tick <= tick ||
            command.rewindTicks < 1 ||
            command.rewindTicks > 120) {
          throw const FormatException('Invalid queued command.');
        }
        (commands[command.tick] ??= []).add(command);
      }
      final outcomes = (json['actionLog'] as List<dynamic>).map((e) {
        final raw = e as Map<String, dynamic>;
        return ToolOutcome(
          ToolCommand.fromJson(raw),
          raw['accepted'] as bool,
          raw['reason'] as String?,
        );
      }).toList();
      _state = SimulationState(
        status: status,
        tick: tick,
        distance: distance,
        pulse: level.pointAtDistance(distance),
        objects: objects,
        remainingUses: budgets,
      );
      _commands
        ..clear()
        ..addAll(commands);
      _history
        ..clear()
        ..addAll(histories);
      _actionLog
        ..clear()
        ..addAll(outcomes);
    } on FormatException {
      rethrow;
    } on Object {
      throw const FormatException('Malformed saved run.');
    }
  }
}
