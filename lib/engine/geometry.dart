import 'dart:math';

import '../models/floor_plan.dart';

const double planEpsilon = 0.05;

double snapMeter(double value) {
  return (value * 10).round() / 10;
}

bool rangesOverlap(double a1, double a2, double b1, double b2) {
  return a1 < b2 - planEpsilon && b1 < a2 - planEpsilon;
}

bool roomsOverlap(PlanRoom a, PlanRoom b) {
  return rangesOverlap(a.x, a.right, b.x, b.right) &&
      rangesOverlap(a.y, a.bottom, b.y, b.bottom);
}

class SharedWall {
  SharedWall({
    required this.horizontal,
    required this.x,
    required this.y,
    required this.length,
  });

  final bool horizontal;
  final double x;
  final double y;
  final double length;
}

SharedWall? sharedWall(PlanRoom a, PlanRoom b) {
  final overlapXStart = a.x > b.x ? a.x : b.x;
  final overlapXEnd = a.right < b.right ? a.right : b.right;
  final overlapYStart = a.y > b.y ? a.y : b.y;
  final overlapYEnd = a.bottom < b.bottom ? a.bottom : b.bottom;
  final overlapX = overlapXEnd - overlapXStart;
  final overlapY = overlapYEnd - overlapYStart;

  final verticalTouch =
      (a.right - b.x).abs() <= planEpsilon ||
      (b.right - a.x).abs() <= planEpsilon;
  if (verticalTouch && overlapY >= 0.9) {
    final wallX = (a.right - b.x).abs() <= planEpsilon ? a.right : b.right;
    return SharedWall(
      horizontal: false,
      x: wallX,
      y: overlapYStart,
      length: overlapY,
    );
  }

  final horizontalTouch =
      (a.bottom - b.y).abs() <= planEpsilon ||
      (b.bottom - a.y).abs() <= planEpsilon;
  if (horizontalTouch && overlapX >= 0.9) {
    final wallY = (a.bottom - b.y).abs() <= planEpsilon ? a.bottom : b.bottom;
    return SharedWall(
      horizontal: true,
      x: overlapXStart,
      y: wallY,
      length: overlapX,
    );
  }

  return null;
}

bool roomTouchesExterior(PlanRoom room, FloorPlan plan) {
  return exteriorWall(room, plan) != null;
}

SharedWall? exteriorWall(PlanRoom room, FloorPlan plan) {
  if (room.width >= 1.2 &&
      roomEdgeNearFootprint(
        room,
        plan.footprint,
        horizontal: true,
        startSide: false,
      )) {
    return SharedWall(
      horizontal: true,
      x: room.x,
      y: room.bottom,
      length: room.width,
    );
  }
  if (room.width >= 1.2 &&
      roomEdgeNearFootprint(
        room,
        plan.footprint,
        horizontal: true,
        startSide: true,
      )) {
    return SharedWall(
      horizontal: true,
      x: room.x,
      y: room.y,
      length: room.width,
    );
  }
  if (room.height >= 1.2 &&
      roomEdgeNearFootprint(
        room,
        plan.footprint,
        horizontal: false,
        startSide: true,
      )) {
    return SharedWall(
      horizontal: false,
      x: room.x,
      y: room.y,
      length: room.height,
    );
  }
  if (room.height >= 1.2 &&
      roomEdgeNearFootprint(
        room,
        plan.footprint,
        horizontal: false,
        startSide: false,
      )) {
    return SharedWall(
      horizontal: false,
      x: room.right,
      y: room.y,
      length: room.height,
    );
  }
  return null;
}

PlanRoom? findRoom(FloorPlan plan, String id) {
  for (final room in plan.rooms) {
    if (room.id == id) {
      return room;
    }
  }
  return null;
}

double distanceBetween(PlanPoint a, PlanPoint b) {
  final dx = a.x - b.x;
  final dy = a.y - b.y;
  return sqrt(dx * dx + dy * dy);
}

double polygonArea(List<PlanPoint> points) {
  if (points.length < 3) {
    return 0;
  }
  var sum = 0.0;
  for (var i = 0; i < points.length; i++) {
    final current = points[i];
    final next = points[(i + 1) % points.length];
    sum += current.x * next.y - next.x * current.y;
  }
  return sum.abs() / 2;
}

List<double> polygonEdgeLengths(List<PlanPoint> points) {
  final lengths = <double>[];
  if (points.length < 2) {
    return lengths;
  }
  for (var i = 0; i < points.length; i++) {
    lengths.add(distanceBetween(points[i], points[(i + 1) % points.length]));
  }
  return lengths;
}

bool pointInPolygon(double x, double y, List<PlanPoint> points) {
  var inside = false;
  for (var i = 0, j = points.length - 1; i < points.length; j = i++) {
    final xi = points[i].x;
    final yi = points[i].y;
    final xj = points[j].x;
    final yj = points[j].y;
    final intersects =
        ((yi > y) != (yj > y)) &&
        (x < (xj - xi) * (y - yi) / ((yj - yi) + 0.0000001) + xi);
    if (intersects) {
      inside = !inside;
    }
  }
  return inside;
}

double distanceToSegment(double x, double y, PlanPoint a, PlanPoint b) {
  final dx = b.x - a.x;
  final dy = b.y - a.y;
  final length2 = dx * dx + dy * dy;
  if (length2 <= 0.0000001) {
    return distanceBetween(PlanPoint(x: x, y: y), a);
  }
  var t = ((x - a.x) * dx + (y - a.y) * dy) / length2;
  if (t < 0) {
    t = 0;
  }
  if (t > 1) {
    t = 1;
  }
  return distanceBetween(
    PlanPoint(x: x, y: y),
    PlanPoint(x: a.x + t * dx, y: a.y + t * dy),
  );
}

double distanceToPolygonEdges(double x, double y, List<PlanPoint> points) {
  var best = double.infinity;
  for (var i = 0; i < points.length; i++) {
    final distance = distanceToSegment(
      x,
      y,
      points[i],
      points[(i + 1) % points.length],
    );
    if (distance < best) {
      best = distance;
    }
  }
  return best;
}

class Bounds {
  Bounds({
    required this.minX,
    required this.minY,
    required this.maxX,
    required this.maxY,
  });

  final double minX;
  final double minY;
  final double maxX;
  final double maxY;

  double get width => maxX - minX;
  double get height => maxY - minY;
}

Bounds polygonBounds(List<PlanPoint> points) {
  var minX = points.first.x;
  var minY = points.first.y;
  var maxX = points.first.x;
  var maxY = points.first.y;
  for (final point in points) {
    if (point.x < minX) {
      minX = point.x;
    }
    if (point.y < minY) {
      minY = point.y;
    }
    if (point.x > maxX) {
      maxX = point.x;
    }
    if (point.y > maxY) {
      maxY = point.y;
    }
  }
  return Bounds(minX: minX, minY: minY, maxX: maxX, maxY: maxY);
}

Footprint normalizeFootprint(Footprint footprint) {
  final bounds = polygonBounds(footprint.points);
  return Footprint(
    points: footprint.points
        .map(
          (point) =>
              PlanPoint(x: point.x - bounds.minX, y: point.y - bounds.minY),
        )
        .toList(),
  );
}

bool roomInsideFootprint(PlanRoom room, Footprint footprint) {
  const step = 0.35;
  var x = room.x + 0.08;
  while (x <= room.right - 0.08) {
    var y = room.y + 0.08;
    while (y <= room.bottom - 0.08) {
      if (!pointInPolygon(x, y, footprint.points)) {
        return false;
      }
      y += step;
    }
    x += step;
  }
  return pointInPolygon(
    room.x + room.width / 2,
    room.y + room.height / 2,
    footprint.points,
  );
}

bool roomEdgeNearFootprint(
  PlanRoom room,
  Footprint footprint, {
  required bool horizontal,
  required bool startSide,
}) {
  const samples = 5;
  var closeCount = 0;
  for (var i = 1; i <= samples; i++) {
    final t = i / (samples + 1);
    late double x;
    late double y;
    if (horizontal && startSide) {
      x = room.x + room.width * t;
      y = room.y;
    } else if (horizontal && !startSide) {
      x = room.x + room.width * t;
      y = room.bottom;
    } else if (!horizontal && startSide) {
      x = room.x;
      y = room.y + room.height * t;
    } else {
      x = room.right;
      y = room.y + room.height * t;
    }
    if (distanceToPolygonEdges(x, y, footprint.points) <= 0.28) {
      closeCount += 1;
    }
  }
  return closeCount >= 3;
}
