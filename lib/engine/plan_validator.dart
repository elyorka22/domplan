import '../models/floor_plan.dart';
import 'geometry.dart';

class PlanValidator {
  List<PlanIssue> validate(FloorPlan plan, PlanBrief brief) {
    final issues = <PlanIssue>[];
    _checkBounds(plan, issues);
    _checkOverlaps(plan, issues);
    _checkSizes(plan, issues);
    _checkArea(plan, brief, issues);
    _checkWindows(plan, issues);
    _checkAccess(plan, issues);
    _checkWetRooms(plan, issues);
    return issues;
  }

  bool hasHardErrors(List<PlanIssue> issues) {
    for (final issue in issues) {
      if (issue.level == 'error') {
        return true;
      }
    }
    return false;
  }

  void _checkBounds(FloorPlan plan, List<PlanIssue> issues) {
    for (final room in plan.rooms) {
      if (room.x < -planEpsilon ||
          room.y < -planEpsilon ||
          room.right > plan.widthM + planEpsilon ||
          room.bottom > plan.heightM + planEpsilon ||
          !roomInsideFootprint(room, plan.footprint)) {
        issues.add(
          PlanIssue(
            level: 'error',
            message: '${room.name} выходит за контур дома.',
          ),
        );
      }
    }
  }

  void _checkOverlaps(FloorPlan plan, List<PlanIssue> issues) {
    for (var i = 0; i < plan.rooms.length; i++) {
      for (var j = i + 1; j < plan.rooms.length; j++) {
        if (roomsOverlap(plan.rooms[i], plan.rooms[j])) {
          issues.add(
            PlanIssue(
              level: 'error',
              message:
                  '${plan.rooms[i].name} пересекается с ${plan.rooms[j].name}.',
            ),
          );
        }
      }
    }
  }

  void _checkSizes(FloorPlan plan, List<PlanIssue> issues) {
    for (final room in plan.rooms) {
      if (room.areaM2 + 0.2 < minAreaForType(room.type)) {
        issues.add(
          PlanIssue(
            level: 'warning',
            message:
                '${room.name}: ${room.areaM2.toStringAsFixed(1)} м², лучше от ${minAreaForType(room.type).toStringAsFixed(0)} м².',
          ),
        );
      }
      final minSide = minSideForType(room.type);
      if (room.width + planEpsilon < minSide ||
          room.height + planEpsilon < minSide) {
        issues.add(
          PlanIssue(
            level: 'warning',
            message:
                '${room.name} слишком узкая для комфортного использования.',
          ),
        );
      }
    }
  }

  void _checkArea(FloorPlan plan, PlanBrief brief, List<PlanIssue> issues) {
    if (brief.totalAreaM2 <= 0) {
      return;
    }
    final delta =
        (plan.roomsAreaM2 - brief.totalAreaM2).abs() / brief.totalAreaM2;
    if (delta > 0.18) {
      issues.add(
        PlanIssue(
          level: 'warning',
          message:
              'Сумма комнат ${plan.roomsAreaM2.toStringAsFixed(1)} м² заметно отличается от заданных ${brief.totalAreaM2.toStringAsFixed(0)} м².',
        ),
      );
    }
  }

  void _checkWindows(FloorPlan plan, List<PlanIssue> issues) {
    for (final room in plan.rooms) {
      if (!isHabitable(room.type)) {
        continue;
      }
      var hasWindow = false;
      for (final window in plan.windows) {
        if (window.roomId == room.id) {
          hasWindow = true;
          break;
        }
      }
      if (!hasWindow) {
        issues.add(
          PlanIssue(
            level: 'warning',
            message: 'У комнаты «${room.name}» нет окна на наружной стене.',
          ),
        );
      }
    }
  }

  void _checkAccess(FloorPlan plan, List<PlanIssue> issues) {
    if (plan.rooms.isEmpty) {
      issues.add(PlanIssue(level: 'error', message: 'В плане нет комнат.'));
      return;
    }

    final startId = _startRoomId(plan);
    final visited = <String>{startId};
    final queue = <String>[startId];

    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      for (final door in plan.doors) {
        String? next;
        if (door.fromRoomId == current) {
          next = door.toRoomId;
        } else if (door.toRoomId == current) {
          next = door.fromRoomId;
        }
        if (next == null || next.isEmpty || visited.contains(next)) {
          continue;
        }
        visited.add(next);
        queue.add(next);
      }
    }

    for (final room in plan.rooms) {
      if (!visited.contains(room.id)) {
        issues.add(
          PlanIssue(
            level: 'error',
            message: 'В комнату «${room.name}» нельзя пройти от входа.',
          ),
        );
      }
    }
  }

  void _checkWetRooms(FloorPlan plan, List<PlanIssue> issues) {
    final wet = plan.rooms
        .where((room) => room.type == 'kitchen' || room.type == 'bathroom')
        .toList();
    if (wet.length < 2) {
      return;
    }
    var grouped = false;
    for (var i = 0; i < wet.length; i++) {
      for (var j = i + 1; j < wet.length; j++) {
        if (sharedWall(wet[i], wet[j]) != null) {
          grouped = true;
        }
      }
    }
    if (!grouped) {
      issues.add(
        PlanIssue(
          level: 'warning',
          message:
              'Кухня и санузлы лучше держать ближе друг к другу для инженерии.',
        ),
      );
    }
  }

  String _startRoomId(FloorPlan plan) {
    for (final door in plan.doors) {
      if (door.fromRoomId.isEmpty && door.toRoomId.isNotEmpty) {
        return door.toRoomId;
      }
    }
    for (final room in plan.rooms) {
      if (room.type == 'hall') {
        return room.id;
      }
    }
    for (final room in plan.rooms) {
      if (room.type == 'stairs') {
        return room.id;
      }
    }
    return plan.rooms.first.id;
  }
}
