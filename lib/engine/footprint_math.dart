import '../models/floor_plan.dart';
import 'geometry.dart';

void setFootprintEdgeLength(
  Footprint footprint,
  int edgeIndex,
  double lengthM,
) {
  if (footprint.points.length < 2 || lengthM <= 0.3) {
    return;
  }
  final start = footprint.points[edgeIndex];
  final end = footprint.points[(edgeIndex + 1) % footprint.points.length];
  final current = distanceBetween(start, end);
  if (current < 0.01) {
    return;
  }
  final scale = lengthM / current;
  end.x = start.x + (end.x - start.x) * scale;
  end.y = start.y + (end.y - start.y) * scale;
}

void scaleFootprintToEdge(Footprint footprint, int edgeIndex, double lengthM) {
  if (footprint.points.isEmpty || lengthM <= 0.3) {
    return;
  }
  final start = footprint.points[edgeIndex];
  final end = footprint.points[(edgeIndex + 1) % footprint.points.length];
  final current = distanceBetween(start, end);
  if (current < 0.01) {
    return;
  }
  final scale = lengthM / current;
  final origin = footprint.points.first;
  for (final point in footprint.points) {
    point.x = origin.x + (point.x - origin.x) * scale;
    point.y = origin.y + (point.y - origin.y) * scale;
  }
}

List<PlanPoint> simplifyPolyline(List<PlanPoint> points, double epsilon) {
  if (points.length < 3) {
    return points;
  }
  var maxDistance = 0.0;
  var index = 0;
  final start = points.first;
  final end = points.last;
  for (var i = 1; i < points.length - 1; i++) {
    final distance = distanceToSegment(points[i].x, points[i].y, start, end);
    if (distance > maxDistance) {
      maxDistance = distance;
      index = i;
    }
  }
  if (maxDistance > epsilon) {
    final left = simplifyPolyline(points.sublist(0, index + 1), epsilon);
    final right = simplifyPolyline(points.sublist(index), epsilon);
    return [...left.sublist(0, left.length - 1), ...right];
  }
  return [start, end];
}

Footprint lShapeFootprint() {
  return Footprint(
    points: [
      PlanPoint(x: 0, y: 0),
      PlanPoint(x: 12, y: 0),
      PlanPoint(x: 12, y: 6),
      PlanPoint(x: 7, y: 6),
      PlanPoint(x: 7, y: 10),
      PlanPoint(x: 0, y: 10),
    ],
  );
}
