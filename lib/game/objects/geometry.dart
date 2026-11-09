import 'dart:math' as math;

final class WorldPoint {
  const WorldPoint(this.x, this.y);

  final int x;
  final int y;

  @override
  bool operator ==(Object other) =>
      other is WorldPoint && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'WorldPoint($x, $y)';
}

final class WorldRect {
  const WorldRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  double get right => left + width;
  double get bottom => top + height;
}

/// Exact distance test between a swept circle and an axis-aligned rectangle.
/// Unlike expanding an AABB alone, this keeps the rounded corner geometry.
bool sweptCircleHitsRect(
  double ax,
  double ay,
  double bx,
  double by,
  double radius,
  WorldRect rect,
) {
  double pointRectDistance2(double x, double y) {
    final dx = math.max(rect.left - x, math.max(0.0, x - rect.right));
    final dy = math.max(rect.top - y, math.max(0.0, y - rect.bottom));
    return dx * dx + dy * dy;
  }

  final dx = bx - ax;
  final dy = by - ay;
  var tMin = 0.0;
  var tMax = 1.0;
  bool clip(double origin, double delta, double low, double high) {
    if (delta == 0) return origin >= low && origin <= high;
    var t1 = (low - origin) / delta;
    var t2 = (high - origin) / delta;
    if (t1 > t2) {
      final swap = t1;
      t1 = t2;
      t2 = swap;
    }
    tMin = math.max(tMin, t1);
    tMax = math.min(tMax, t2);
    return tMin <= tMax;
  }

  if (clip(ax, dx, rect.left, rect.right) &&
      clip(ay, dy, rect.top, rect.bottom)) {
    return true;
  }
  var distance2 = math.min(
    pointRectDistance2(ax, ay),
    pointRectDistance2(bx, by),
  );
  final length2 = dx * dx + dy * dy;
  for (final x in [rect.left, rect.right]) {
    for (final y in [rect.top, rect.bottom]) {
      final t = length2 == 0
          ? 0.0
          : (((x - ax) * dx + (y - ay) * dy) / length2).clamp(0.0, 1.0);
      final cx = ax + t * dx - x;
      final cy = ay + t * dy - y;
      distance2 = math.min(distance2, cx * cx + cy * cy);
    }
  }
  return distance2 <= radius * radius;
}
