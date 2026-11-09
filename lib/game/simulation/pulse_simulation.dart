import 'dart:math' as math;

import '../../levels/level_definition.dart';
import '../objects/geometry.dart';
import '../tools/tool_command.dart';

enum SimulationStatus { ready, running, won, lost }

final class SimulationState {
  const SimulationState({
    required this.status,
    required this.tick,
    required this.distance,
    required this.pulse,
    required this.barrierTick,
    required this.barrierFrozen,
  });

  final SimulationStatus status;
  final int tick;
  final int distance;
  final WorldPoint pulse;
  final int barrierTick;
  final bool barrierFrozen;

  Map<String, Object?> toJson() => {
    'status': status.name,
    'tick': tick,
    'distance': distance,
    'pulse': [pulse.x, pulse.y],
    'barrierTick': barrierTick,
    'barrierFrozen': barrierFrozen,
  };
}

/// No Flutter, Flame, IO, wall clock, or random state may enter this class.
final class PulseSimulation {
  PulseSimulation(this.level) {
    reset();
  }

  final LevelDefinition level;
  late SimulationState _state;
  final Map<int, List<GameTool>> _commands = {};
  SimulationState get state => _state;

  void reset() {
    _commands.clear();
    _state = SimulationState(
      status: SimulationStatus.ready,
      tick: 0,
      distance: 0,
      pulse: level.path.first,
      barrierTick: 0,
      barrierFrozen: false,
    );
  }

  void start() {
    if (_state.status != SimulationStatus.ready) return;
    _state = SimulationState(
      status: SimulationStatus.running,
      tick: 0,
      distance: 0,
      pulse: level.path.first,
      barrierTick: 0,
      barrierFrozen: false,
    );
  }

  void schedule(ToolCommand command) {
    if (command.tick <= _state.tick) {
      throw ArgumentError('Commands must target a future tick.');
    }
    (_commands[command.tick] ??= []).add(command.tool);
  }

  void step() {
    final before = _state;
    if (before.status != SimulationStatus.running) return;
    final tick = before.tick + 1;
    var frozen = before.barrierFrozen;
    for (final tool in _commands.remove(tick) ?? const <GameTool>[]) {
      switch (tool) {
        case GameTool.pauseBarrier:
          frozen = !frozen;
      }
    }
    final barrierTick = before.barrierTick + (frozen ? 0 : 1);
    final distance = math.min(
      before.distance + level.pulseSpeed,
      level.totalDistance,
    );
    final travel = level.travel(before.distance, distance);
    final oldY = level.barrier.centerAtTick(before.barrierTick);
    final newY = level.barrier.centerAtTick(barrierTick);
    final localRect = WorldRect(
      left: -level.barrier.width / 2,
      top: -level.barrier.height / 2,
      width: level.barrier.width.toDouble(),
      height: level.barrier.height.toDouble(),
    );
    var hit = false;
    for (var i = 1; i < travel.length; i++) {
      final a = travel[i - 1];
      final b = travel[i];
      final fractionA = (a.distance - before.distance) / level.pulseSpeed;
      final fractionB = (b.distance - before.distance) / level.pulseSpeed;
      hit = sweptCircleHitsRect(
        (a.point.x - level.barrier.x).toDouble(),
        a.point.y - (oldY + (newY - oldY) * fractionA),
        (b.point.x - level.barrier.x).toDouble(),
        b.point.y - (oldY + (newY - oldY) * fractionB),
        level.pulseRadius.toDouble(),
        localRect,
      );
      if (hit) break;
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
      barrierTick: barrierTick,
      barrierFrozen: frozen,
    );
  }
}
