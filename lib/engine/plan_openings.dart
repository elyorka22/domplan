import '../models/floor_plan.dart';
import 'geometry.dart';

void rebuildOpenings(FloorPlan plan) {
  plan.doors = [];
  plan.windows = [];
  if (plan.floorNumber <= 1) {
    _addEntrance(plan);
  }
  _addInteriorDoors(plan);
  _addWindows(plan);
}

void _addEntrance(FloorPlan plan) {
  PlanRoom? hall;
  for (final room in plan.rooms) {
    if (room.type == 'hall') {
      hall = room;
      break;
    }
  }
  hall ??= plan.rooms.isEmpty ? null : plan.rooms.first;
  if (hall == null) {
    return;
  }

  final wall = exteriorWall(hall, plan);
  if (wall == null) {
    return;
  }

  const doorWidth = 0.9;
  if (wall.horizontal) {
    plan.doors.add(
      PlanDoor(
        id: 'entrance',
        fromRoomId: '',
        toRoomId: hall.id,
        x: wall.x + (wall.length - doorWidth) / 2,
        y: wall.y,
        width: doorWidth,
        horizontal: true,
      ),
    );
  } else {
    plan.doors.add(
      PlanDoor(
        id: 'entrance',
        fromRoomId: '',
        toRoomId: hall.id,
        x: wall.x,
        y: wall.y + (wall.length - doorWidth) / 2,
        width: doorWidth,
        horizontal: false,
      ),
    );
  }
}

void _addInteriorDoors(FloorPlan plan) {
  var doorIndex = 1;
  for (var i = 0; i < plan.rooms.length; i++) {
    for (var j = i + 1; j < plan.rooms.length; j++) {
      final a = plan.rooms[i];
      final b = plan.rooms[j];
      final wall = sharedWall(a, b);
      if (wall == null) {
        continue;
      }
      const doorWidth = 0.8;
      if (wall.length < doorWidth + 0.2) {
        continue;
      }
      if (wall.horizontal) {
        plan.doors.add(
          PlanDoor(
            id: 'door_$doorIndex',
            fromRoomId: a.id,
            toRoomId: b.id,
            x: wall.x + (wall.length - doorWidth) / 2,
            y: wall.y,
            width: doorWidth,
            horizontal: true,
          ),
        );
      } else {
        plan.doors.add(
          PlanDoor(
            id: 'door_$doorIndex',
            fromRoomId: a.id,
            toRoomId: b.id,
            x: wall.x,
            y: wall.y + (wall.length - doorWidth) / 2,
            width: doorWidth,
            horizontal: false,
          ),
        );
      }
      doorIndex += 1;
    }
  }
}

void _addWindows(FloorPlan plan) {
  var windowIndex = 1;
  for (final room in plan.rooms) {
    if (!isHabitable(room.type) && room.type != 'bathroom') {
      continue;
    }
    final wall = exteriorWall(room, plan);
    if (wall == null) {
      continue;
    }
    final windowWidth = room.type == 'bathroom' ? 0.6 : 1.2;
    if (wall.length < windowWidth + 0.3) {
      continue;
    }
    if (wall.horizontal) {
      plan.windows.add(
        PlanWindow(
          id: 'window_$windowIndex',
          roomId: room.id,
          x: wall.x + (wall.length - windowWidth) / 2,
          y: wall.y,
          width: windowWidth,
          horizontal: true,
        ),
      );
    } else {
      plan.windows.add(
        PlanWindow(
          id: 'window_$windowIndex',
          roomId: room.id,
          x: wall.x,
          y: wall.y + (wall.length - windowWidth) / 2,
          width: windowWidth,
          horizontal: false,
        ),
      );
    }
    windowIndex += 1;
  }
}
