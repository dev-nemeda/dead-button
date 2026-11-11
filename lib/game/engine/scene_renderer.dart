import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../levels/level_definition.dart';
import '../objects/geometry.dart';
import '../simulation/pulse_simulation.dart';
import '../tools/tool_command.dart';

/// One transform is shared by the canvas and the native screen-space targets.
final class SceneViewport {
  SceneViewport(LevelDefinition level, Size size)
    : scale = math.min(size.width / level.width, size.height / level.height) {
    offset = Offset(
      (size.width - level.width * scale) / 2,
      (size.height - level.height * scale) / 2,
    );
  }

  final double scale;
  late final Offset offset;

  Rect objectRect(ObjectDefinition object, ObjectState state) {
    final rect = object.rectAtTick(state.motionTick);
    return Rect.fromLTWH(
      offset.dx + rect.left * scale,
      offset.dy + rect.top * scale,
      rect.width * scale,
      rect.height * scale,
    );
  }

  Rect targetRect(ObjectDefinition object, ObjectState state, Size size) {
    final rect = objectRect(object, state);
    final width = math.max(48.0, rect.width + 12);
    final height = math.max(48.0, rect.height + 12);
    return Rect.fromLTWH(
      (rect.center.dx - width / 2).clamp(
        0.0,
        math.max(0.0, size.width - width),
      ),
      (rect.center.dy - height / 2).clamp(
        0.0,
        math.max(0.0, size.height - height),
      ),
      width,
      height,
    );
  }
}

/// A measured screen-space label, shared by painting and layout inspection.
final class SceneAnnotation {
  SceneAnnotation._(this.text, this.painter, this.bounds);

  final String text;
  final TextPainter painter;
  final Rect bounds;

  void paint(Canvas canvas) => painter.paint(canvas, bounds.topLeft);
  void dispose() => painter.dispose();
}

/// Canvas-only presentation. Puzzle rules live in PulseSimulation.
final class SceneRenderer {
  const SceneRenderer(
    this.level,
    this.colors, {
    this.reduceMotion = false,
    this.textScaler = TextScaler.noScaling,
    this.annotationStyle = const TextStyle(
      fontFamily: 'Roboto',
      fontSize: 12,
      fontWeight: FontWeight.w500,
    ),
  });
  final LevelDefinition level;
  final ColorScheme colors;
  final bool reduceMotion;
  final TextScaler textScaler;
  final TextStyle annotationStyle;

  void paint(
    Canvas canvas,
    Size size, {
    required WorldPoint pulse,
    required Map<String, ObjectState> objects,
    int tick = 0,
    GameTool? selectedTool,
    SimulationStatus status = SimulationStatus.ready,
  }) {
    final viewport = SceneViewport(level, size);
    canvas.save();
    canvas.translate(viewport.offset.dx, viewport.offset.dy);
    canvas.scale(viewport.scale);
    final room = Rect.fromLTWH(16, 16, level.width - 32.0, level.height - 32.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(room, const Radius.circular(32)),
      Paint()..color = colors.surfaceContainer,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(room, const Radius.circular(32)),
      Paint()
        ..color = colors.outlineVariant
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final route = Path()
      ..moveTo(level.path.first.x.toDouble(), level.path.first.y.toDouble());
    for (final p in level.path.skip(1)) {
      route.lineTo(p.x.toDouble(), p.y.toDouble());
    }
    canvas.drawPath(
      route,
      Paint()
        ..color = colors.outlineVariant
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final start = level.path.first;
    final goal = level.path.last;
    canvas.drawCircle(
      Offset(start.x.toDouble(), start.y.toDouble()),
      22,
      Paint()
        ..color = colors.onSurfaceVariant
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      Offset(goal.x.toDouble(), goal.y.toDouble()),
      status == SimulationStatus.won ? 35 : 29,
      Paint()
        ..color = colors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = status == SimulationStatus.won ? 7 : 4,
    );
    canvas.drawCircle(
      Offset(goal.x.toDouble(), goal.y.toDouble()),
      9,
      Paint()..color = colors.primary,
    );
    for (final object in level.objects) {
      final state = objects[object.id] ?? const ObjectState();
      _paintObject(canvas, object, state, tick);
    }
    final center = Offset(pulse.x.toDouble(), pulse.y.toDouble());
    final pulseColor = status == SimulationStatus.lost
        ? colors.error
        : colors.primary;
    canvas.drawCircle(
      center,
      level.pulseRadius + 8.0,
      Paint()..color = colors.surfaceContainer,
    );
    canvas.drawCircle(
      center,
      level.pulseRadius + 6.0,
      Paint()
        ..color = pulseColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = status == SimulationStatus.won ? 4 : 2,
    );
    canvas.drawCircle(
      center,
      level.pulseRadius.toDouble(),
      Paint()
        ..color = status == SimulationStatus.lost
            ? colors.error
            : colors.onSurface,
    );
    if (status == SimulationStatus.lost) {
      final cross = Paint()
        ..color = colors.onError
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        center - const Offset(6, 6),
        center + const Offset(6, 6),
        cross,
      );
      canvas.drawLine(
        center + const Offset(6, -6),
        center + const Offset(-6, 6),
        cross,
      );
    }
    canvas.restore();
    for (final annotation in layoutAnnotations(size, objects: objects)) {
      annotation.paint(canvas);
      annotation.dispose();
    }
  }

  void _paintObject(
    Canvas canvas,
    ObjectDefinition object,
    ObjectState state,
    int tick,
  ) {
    final vertical = object.axis == MotionAxis.vertical;
    if (object.isRotating) {
      canvas.drawCircle(
        Offset(object.fixed.toDouble(), object.min.toDouble()),
        object.height / 2,
        Paint()
          ..color = colors.outlineVariant
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    } else {
      canvas.drawLine(
        vertical
            ? Offset(object.fixed.toDouble(), object.min.toDouble())
            : Offset(object.min.toDouble(), object.fixed.toDouble()),
        vertical
            ? Offset(object.fixed.toDouble(), object.max.toDouble())
            : Offset(object.max.toDouble(), object.fixed.toDouble()),
        Paint()
          ..color = colors.outlineVariant
          ..strokeWidth = 2,
      );
    }
    final frozen = state.pauseTicks > 0;
    final recent =
        state.lastTool != null &&
        state.lastToolTick >= 0 &&
        tick - state.lastToolTick >= 0 &&
        tick - state.lastToolTick < 24;
    final effectColor = switch (state.lastTool) {
      GameTool.rewind => colors.secondary,
      GameTool.reset => colors.primary,
      _ => colors.tertiary,
    };
    final color = frozen
        ? colors.secondary
        : recent
        ? effectColor
        : colors.tertiary;
    final onColor = frozen || (recent && state.lastTool == GameTool.rewind)
        ? colors.onSecondary
        : recent && state.lastTool == GameTool.reset
        ? colors.onPrimary
        : colors.onTertiary;
    if (object.isRotating) {
      _paintRotor(
        canvas,
        object,
        state,
        tick,
        color: color,
        onColor: onColor,
        effectColor: effectColor,
        recent: recent,
      );
      return;
    }
    final rect = object.rectAtTick(state.motionTick);
    final shape = Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shape, const Radius.circular(8)),
      Paint()..color = state.activated ? color : color.withValues(alpha: 0.6),
    );
    if (recent && !reduceMotion) {
      final expansion = (tick - state.lastToolTick) * 1.5 + 8;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          shape.inflate(expansion),
          const Radius.circular(12),
        ),
        Paint()
          ..color = effectColor.withValues(
            alpha: 1 - (tick - state.lastToolTick) / 24,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    final center = shape.center;
    final stroke = Paint()
      ..color = onColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (frozen) {
      canvas.drawLine(
        center + const Offset(-5, -9),
        center + const Offset(-5, 9),
        stroke,
      );
      canvas.drawLine(
        center + const Offset(5, -9),
        center + const Offset(5, 9),
        stroke,
      );
    } else {
      final direction = object.directionAtTick(state.motionTick).toDouble();
      final axis = vertical
          ? Offset(0, direction * 10)
          : Offset(direction * 10, 0);
      final wing = vertical ? const Offset(6, 0) : const Offset(0, 6);
      canvas.drawLine(center - axis, center + axis, stroke);
      canvas.drawLine(center + axis, center + wing, stroke);
      canvas.drawLine(center + axis, center - wing, stroke);
    }
  }

  void _paintRotor(
    Canvas canvas,
    ObjectDefinition object,
    ObjectState state,
    int tick, {
    required Color color,
    required Color onColor,
    required Color effectColor,
    required bool recent,
  }) {
    final position = object.positionAtTick(state.motionTick);
    final center = Offset(position.x.toDouble(), position.y.toDouble());
    final direction = object.rotationVectorAtTick(state.motionTick);
    final halfLine = (object.height - object.width) / 2;
    final end = Offset(
      direction.x * halfLine / 1024,
      direction.y * halfLine / 1024,
    );
    if (recent && !reduceMotion) {
      final expansion = (tick - state.lastToolTick) * 1.5 + 8;
      canvas.drawLine(
        center - end,
        center + end,
        Paint()
          ..color = effectColor.withValues(
            alpha: (1 - (tick - state.lastToolTick) / 24) * 0.35,
          )
          ..strokeWidth = object.width + expansion * 2
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawLine(
      center - end,
      center + end,
      Paint()
        ..color = state.activated ? color : color.withValues(alpha: 0.6)
        ..strokeWidth = object.width.toDouble()
        ..strokeCap = StrokeCap.round,
    );
    final stroke = Paint()
      ..color = onColor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    if (state.pauseTicks > 0) {
      for (final x in [-4.0, 4.0]) {
        canvas.drawLine(center + Offset(x, -6), center + Offset(x, 6), stroke);
      }
    } else {
      canvas.drawCircle(
        center,
        math.min(6, object.width / 4),
        Paint()..color = onColor,
      );
      // A stationary clockwise cue remains legible with reduced motion too.
      final radius = object.height / 2 + 8;
      final orbit = Rect.fromCircle(center: center, radius: radius);
      final arrow = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(orbit, -math.pi / 2 - 0.35, 0.7, false, arrow);
      final tip =
          center + Offset(radius * math.sin(0.35), -radius * math.cos(0.35));
      canvas.drawLine(tip, tip + const Offset(-8, -7), arrow);
      canvas.drawLine(tip, tip + const Offset(-10, 4), arrow);
    }
  }

  /// Caller owns the returned painters and must dispose them after use.
  List<SceneAnnotation> layoutAnnotations(
    Size size, {
    required Map<String, ObjectState> objects,
  }) {
    const inset = 8.0;
    if (size.width <= inset * 2 || size.height <= inset * 2) return [];
    final viewport = SceneViewport(level, size);
    final annotations = <SceneAnnotation>[];
    void add(
      String label,
      Offset Function(Size textSize) preferredPosition, {
      Color? color,
    }) {
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: annotationStyle.copyWith(
            fontSize: math.max(12, annotationStyle.fontSize ?? 12),
            color: color ?? colors.onSurfaceVariant,
          ),
        ),
        textScaler: textScaler,
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: size.width - inset * 2);
      if (text.height > size.height - inset * 2) {
        text.dispose();
        return;
      }
      final preferred = preferredPosition(text.size);
      final topLeft = Offset(
        preferred.dx.clamp(inset, size.width - inset - text.width),
        preferred.dy.clamp(inset, size.height - inset - text.height),
      );
      annotations.add(SceneAnnotation._(label, text, topLeft & text.size));
    }

    final start =
        viewport.offset +
        Offset(
          level.path.first.x * viewport.scale,
          level.path.first.y * viewport.scale,
        );
    final goal =
        viewport.offset +
        Offset(
          level.path.last.x * viewport.scale,
          level.path.last.y * viewport.scale,
        );
    add(
      'START',
      (text) =>
          Offset(start.dx - text.width / 2, start.dy + 22 * viewport.scale + 8),
    );
    add(
      'ZIEL',
      (text) => Offset(
        goal.dx - text.width / 2,
        goal.dy - 29 * viewport.scale - 8 - text.height,
      ),
    );
    for (final object in level.objects) {
      final rect = viewport.objectRect(
        object,
        objects[object.id] ?? const ObjectState(),
      );
      add(
        object.label,
        (text) => Offset(
          rect.right + 8 + text.width <= size.width - inset
              ? rect.right + 8
              : rect.left - 8 - text.width,
          rect.center.dy - text.height / 2,
        ),
        color: colors.onSurface,
      );
    }
    return annotations;
  }
}
