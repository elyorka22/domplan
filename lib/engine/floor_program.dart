import '../models/floor_plan.dart';

int clampFloorCount(int floors) {
  if (floors < 1) {
    return 1;
  }
  if (floors > 6) {
    return 6;
  }
  return floors;
}

List<RoomSpec> roomsForFloor(PlanBrief brief, int floorNumber) {
  if (brief.floors <= 1) {
    return List<RoomSpec>.from(brief.rooms);
  }

  final rooms = <RoomSpec>[
    RoomSpec(type: 'stairs', name: 'Лестница', targetAreaM2: 4),
  ];

  if (floorNumber == 1) {
    for (final room in brief.rooms) {
      if (room.type == 'bedroom' || room.type == 'bathroom') {
        continue;
      }
      rooms.add(room);
    }
    rooms.add(RoomSpec(type: 'bathroom', name: 'Санузел 1', targetAreaM2: 4.2));
    return rooms;
  }

  rooms.add(
    RoomSpec(type: 'hall', name: 'Холл $floorNumber этажа', targetAreaM2: 4),
  );

  final bedrooms = brief.rooms.where((room) => room.type == 'bedroom').toList();
  final upperFloors = brief.floors - 1;
  for (var i = 0; i < bedrooms.length; i++) {
    final targetFloor = 2 + (i % upperFloors);
    if (targetFloor == floorNumber) {
      rooms.add(bedrooms[i]);
    }
  }

  final bathrooms = brief.rooms
      .where((room) => room.type == 'bathroom')
      .toList();
  if (bathrooms.isEmpty) {
    rooms.add(
      RoomSpec(
        type: 'bathroom',
        name: 'Санузел $floorNumber',
        targetAreaM2: 4.2,
      ),
    );
  } else {
    for (var i = 0; i < bathrooms.length; i++) {
      final targetFloor = 2 + (i % upperFloors);
      if (targetFloor == floorNumber) {
        rooms.add(bathrooms[i]);
      }
    }
    final hasBathroom = rooms.any((room) => room.type == 'bathroom');
    if (!hasBathroom) {
      rooms.add(
        RoomSpec(
          type: 'bathroom',
          name: 'Санузел $floorNumber',
          targetAreaM2: 4.2,
        ),
      );
    }
  }

  return rooms;
}

PlanBrief briefForFloor(PlanBrief brief, int floorNumber) {
  return PlanBrief(
    prompt: brief.prompt,
    totalAreaM2: brief.totalAreaM2,
    rooms: roomsForFloor(brief, floorNumber),
    footprint: brief.footprint,
    floors: brief.floors,
  );
}

PlanRoom? findStairs(FloorPlan plan) {
  for (final room in plan.rooms) {
    if (room.type == 'stairs') {
      return room;
    }
  }
  return null;
}
