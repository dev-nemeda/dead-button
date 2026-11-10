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

/// Conservative capsule sweep between adjacent fixed rotor directions.
///
/// The convex hull covers both rods and their interpolation. An extra 1/128 of
/// the centerline half-length bounds the circular arc's sagitta and the rounded
/// integer directions for each <= 11.25-degree sector. The caller splits larger
/// turns into those sectors. An unchanged pose gets the exact static capsule.
bool sweptCircleHitsRotatingCapsule(
  double ax,
  double ay,
  double bx,
  double by,
  double radius, {
  required WorldPoint center,
  required WorldPoint fromDirection,
  required WorldPoint toDirection,
  required int length,
  required int thickness,
}) {
  final halfLine = (length - thickness) / 2;
  final points = <({double x, double y})>[];
  for (final direction in [fromDirection, toDirection]) {
    final dx = direction.x * halfLine / 1024;
    final dy = direction.y * halfLine / 1024;
    points.add((x: center.x - dx, y: center.y - dy));
    points.add((x: center.x + dx, y: center.y + dy));
  }
  points.sort((a, b) {
    final x = a.x.compareTo(b.x);
    return x == 0 ? a.y.compareTo(b.y) : x;
  });
  double cross(
    ({double x, double y}) a,
    ({double x, double y}) b,
    ({double x, double y}) c,
  ) => (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);

  final lower = <({double x, double y})>[];
  final upper = <({double x, double y})>[];
  for (final p in points) {
    while (lower.length >= 2 &&
        cross(lower[lower.length - 2], lower.last, p) <= 0) {
      lower.removeLast();
    }
    lower.add(p);
  }
  for (final p in points.reversed) {
    while (upper.length >= 2 &&
        cross(upper[upper.length - 2], upper.last, p) <= 0) {
      upper.removeLast();
    }
    upper.add(p);
  }
  final hull = [
    ...lower.take(lower.length - 1),
    ...upper.take(upper.length - 1),
  ];
  bool inside(double x, double y) =>
      hull.length >= 3 &&
      List.generate(hull.length, (i) => i).every(
        (i) => cross(hull[i], hull[(i + 1) % hull.length], (x: x, y: y)) >= 0,
      );
  if (inside(ax, ay) || inside(bx, by)) return true;

  final padding = fromDirection == toDirection ? 0.0 : halfLine / 128;
  final reach = radius + thickness / 2 + padding;
  for (var i = 0; i < hull.length; i++) {
    final a = hull[i];
    final b = hull[(i + 1) % hull.length];
    if (_segmentDistanceSquared(ax, ay, bx, by, a.x, a.y, b.x, b.y) <=
        reach * reach) {
      return true;
    }
  }
  return false;
}

double _segmentDistanceSquared(
  double ax,
  double ay,
  double bx,
  double by,
  double cx,
  double cy,
  double dx,
  double dy,
) {
  final abx = bx - ax;
  final aby = by - ay;
  final cdx = dx - cx;
  final cdy = dy - cy;
  final denominator = abx * cdy - aby * cdx;
  if (denominator != 0) {
    final acx = cx - ax;
    final acy = cy - ay;
    final t = (acx * cdy - acy * cdx) / denominator;
    final u = (acx * aby - acy * abx) / denominator;
    if (t >= 0 && t <= 1 && u >= 0 && u <= 1) return 0;
  }
  double pointDistance(
    double px,
    double py,
    double qx,
    double qy,
    double rx,
    double ry,
  ) {
    final vx = rx - qx;
    final vy = ry - qy;
    final length2 = vx * vx + vy * vy;
    final t = length2 == 0
        ? 0.0
        : (((px - qx) * vx + (py - qy) * vy) / length2).clamp(0.0, 1.0);
    final x = px - qx - t * vx;
    final y = py - qy - t * vy;
    return x * x + y * y;
  }

  return math.min(
    math.min(
      pointDistance(ax, ay, cx, cy, dx, dy),
      pointDistance(bx, by, cx, cy, dx, dy),
    ),
    math.min(
      pointDistance(cx, cy, ax, ay, bx, by),
      pointDistance(dx, dy, ax, ay, bx, by),
    ),
  );
}
