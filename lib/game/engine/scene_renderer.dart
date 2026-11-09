import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../levels/level_definition.dart';
import '../objects/geometry.dart';
import '../simulation/pulse_simulation.dart';

/// Canvas-only presentation, shared by Flame and the decorative home preview.
final class SceneRenderer {
  const SceneRenderer(this.level, this.colors);
  final LevelDefinition level;
  final ColorScheme colors;

  void paint(
    Canvas canvas,
    Size size, {
    required WorldPoint pulse,
    required int barrierTick,
    required bool frozen,
    SimulationStatus status = SimulationStatus.ready,
  }) {
    final scale = math.min(
      size.width / level.width,
      size.height / level.height,
    );
    canvas.save();
    canvas.translate(
      (size.width - level.width * scale) / 2,
      (size.height - level.height * scale) / 2,
    );
    canvas.scale(scale);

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
      29,
      Paint()
        ..color = colors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(
      Offset(goal.x.toDouble(), goal.y.toDouble()),
      9,
      Paint()..color = colors.primary,
    );

    // The vertical guide shows the barrier's range, not an ornamental grid.
    canvas.drawLine(
      Offset(level.barrier.x.toDouble(), level.barrier.minY.toDouble()),
      Offset(level.barrier.x.toDouble(), level.barrier.maxY.toDouble()),
      Paint()
        ..color = colors.outlineVariant
        ..strokeWidth = 2,
    );
    final b = level.barrier.rectAtTick(barrierTick);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(b.left, b.top, b.width, b.height),
        const Radius.circular(8),
      ),
      Paint()..color = frozen ? colors.secondary : colors.tertiary,
    );
    final barY = level.barrier.centerAtTick(barrierTick).toDouble();
    final barX = level.barrier.x.toDouble();
    final symbol = Paint()
      ..color = frozen ? colors.onSecondary : colors.onTertiary
      ..strokeWidth = 4;
    if (frozen) {
      canvas.drawLine(
        Offset(barX - 5, barY - 12),
        Offset(barX - 5, barY + 12),
        symbol,
      );
      canvas.drawLine(
        Offset(barX + 5, barY - 12),
        Offset(barX + 5, barY + 12),
        symbol,
      );
    } else {
      canvas.drawLine(
        Offset(level.barrier.x.toDouble(), barY - 12),
        Offset(level.barrier.x.toDouble(), barY + 12),
        symbol,
      );
      canvas.drawLine(
        Offset(barX - 6, barY - 5),
        Offset(barX, barY - 12),
        symbol,
      );
      canvas.drawLine(
        Offset(barX, barY + 12),
        Offset(barX + 6, barY + 5),
        symbol,
      );
    }

    final center = Offset(pulse.x.toDouble(), pulse.y.toDouble());
    canvas.drawCircle(
      center,
      level.pulseRadius + 8.0,
      Paint()..color = colors.surfaceContainer,
    );
    canvas.drawCircle(
      center,
      level.pulseRadius + 6.0,
      Paint()
        ..color = status == SimulationStatus.lost
            ? colors.tertiary
            : colors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(
      center,
      level.pulseRadius.toDouble(),
      Paint()
        ..color = status == SimulationStatus.lost
            ? colors.tertiary
            : colors.onSurface,
    );
    _label(canvas, 'START', Offset(start.x - 45.0, start.y + 44.0));
    _label(canvas, 'ZIEL', Offset(goal.x - 34.0, goal.y - 70.0));
    canvas.restore();
  }

  void _label(Canvas canvas, String label, Offset offset) {
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 26,
          fontWeight: FontWeight.w500,
          letterSpacing: 2,
          color: colors.onSurfaceVariant,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, offset);
    text.dispose();
  }
}
