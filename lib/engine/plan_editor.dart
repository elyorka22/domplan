import '../models/floor_plan.dart';
import 'geometry.dart';
import 'plan_openings.dart';

class PlanEditor {
  bool resizeRoom(
    FloorPlan plan,
    String roomId,
    double deltaWidth,
    double deltaHeight,
  ) {
    final room = findRoom(plan, roomId);
    if (room == null) {
      return false;
    }
    if (room.type == 'hall' || room.type == 'stairs') {
      return false;
    }

    final nextWidth = snapMeter(room.width + deltaWidth);
    final nextHeight = snapMeter(room.height + deltaHeight);
    if (nextWidth < minSideForType(room.type) ||
        nextHeight < minSideForType(room.type)) {
      return false;
    }

    final neighborRight = _neighborOnRight(plan, room);
    final neighborBelow = _neighborBelow(plan, room);

    if (deltaWidth != 0) {
      if (neighborRight == null) {
        if (room.x + nextWidth > plan.widthM + planEpsilon) {
          return false;
        }
      } else {
        final neighborNextWidth = snapMeter(neighborRight.width - deltaWidth);
        if (neighborNextWidth < minSideForType(neighborRight.type)) {
          return false;
        }
        neighborRight.x = snapMeter(neighborRight.x + deltaWidth);
        neighborRight.width = neighborNextWidth;
      }
      room.width = nextWidth;
    }

    if (deltaHeight != 0) {
      if (neighborBelow == null) {
        if (room.y + nextHeight > plan.heightM + planEpsilon) {
          return false;
        }
      } else {
        final neighborNextHeight = snapMeter(
          neighborBelow.height - deltaHeight,
        );
        if (neighborNextHeight < minSideForType(neighborBelow.type)) {
          return false;
        }
        neighborBelow.y = snapMeter(neighborBelow.y + deltaHeight);
        neighborBelow.height = neighborNextHeight;
      }
      room.height = nextHeight;
    }

    rebuildOpenings(plan);
    return true;
  }

  PlanRoom? _neighborOnRight(FloorPlan plan, PlanRoom room) {
    for (final other in plan.rooms) {
      if (other.id == room.id) {
        continue;
      }
      final sameVertical = rangesOverlap(
        room.y,
        room.bottom,
        other.y,
        other.bottom,
      );
      if (sameVertical && (other.x - room.right).abs() <= planEpsilon) {
        return other;
      }
    }
    return null;
  }

  PlanRoom? _neighborBelow(FloorPlan plan, PlanRoom room) {
    for (final other in plan.rooms) {
      if (other.id == room.id) {
        continue;
      }
      final sameHorizontal = rangesOverlap(
        room.x,
        room.right,
        other.x,
        other.right,
      );
      if (sameHorizontal && (other.y - room.bottom).abs() <= planEpsilon) {
        return other;
      }
    }
    return null;
  }
}
