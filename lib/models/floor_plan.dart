class RoomSpec {
  RoomSpec({
    required this.type,
    required this.name,
    required this.targetAreaM2,
  });

  final String type;
  final String name;
  final double targetAreaM2;

  Map<String, dynamic> toJson() {
    return {'type': type, 'name': name, 'targetAreaM2': targetAreaM2};
  }

  factory RoomSpec.fromJson(Map<String, dynamic> json) {
    return RoomSpec(
      type: json['type'] as String,
      name: json['name'] as String,
      targetAreaM2: (json['targetAreaM2'] as num).toDouble(),
    );
  }
}

class PlanPoint {
  PlanPoint({required this.x, required this.y});

  double x;
  double y;

  Map<String, dynamic> toJson() {
    return {'x': x, 'y': y};
  }

  factory PlanPoint.fromJson(Map<String, dynamic> json) {
    return PlanPoint(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
    );
  }

  PlanPoint copy() {
    return PlanPoint(x: x, y: y);
  }
}

class Footprint {
  Footprint({required this.points});

  List<PlanPoint> points;

  Map<String, dynamic> toJson() {
    return {'points': points.map((point) => point.toJson()).toList()};
  }

  factory Footprint.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List<dynamic>? ?? [];
    return Footprint(
      points: rawPoints
          .map((item) => PlanPoint.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  factory Footprint.rectangle(double width, double height) {
    return Footprint(
      points: [
        PlanPoint(x: 0, y: 0),
        PlanPoint(x: width, y: 0),
        PlanPoint(x: width, y: height),
        PlanPoint(x: 0, y: height),
      ],
    );
  }

  Footprint copy() {
    return Footprint(points: points.map((point) => point.copy()).toList());
  }
}

class PlotZone {
  PlotZone({
    required this.type,
    required this.name,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final String type;
  final String name;
  double x;
  double y;
  double width;
  double height;

  double get areaM2 => width * height;

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'name': name,
      'x': x,
      'y': y,
      'width': width,
      'height': height,
    };
  }

  factory PlotZone.fromJson(Map<String, dynamic> json) {
    return PlotZone(
      type: json['type'] as String? ?? 'yard',
      name: json['name'] as String? ?? 'Двор',
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      width: (json['width'] as num?)?.toDouble() ?? 0,
      height: (json['height'] as num?)?.toDouble() ?? 0,
    );
  }

  PlotZone copy() {
    return PlotZone(
      type: type,
      name: name,
      x: x,
      y: y,
      width: width,
      height: height,
    );
  }
}

class PlotPlan {
  PlotPlan({required this.widthM, required this.heightM, required this.zones});

  double widthM;
  double heightM;
  List<PlotZone> zones;

  Map<String, dynamic> toJson() {
    return {
      'widthM': widthM,
      'heightM': heightM,
      'zones': zones.map((zone) => zone.toJson()).toList(),
    };
  }

  factory PlotPlan.fromJson(Map<String, dynamic> json) {
    final rawZones = json['zones'] as List<dynamic>? ?? [];
    return PlotPlan(
      widthM: (json['widthM'] as num?)?.toDouble() ?? 20,
      heightM: (json['heightM'] as num?)?.toDouble() ?? 30,
      zones: rawZones
          .map((item) => PlotZone.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  PlotPlan copy() {
    return PlotPlan(
      widthM: widthM,
      heightM: heightM,
      zones: zones.map((zone) => zone.copy()).toList(),
    );
  }
}

class PlanBrief {
  PlanBrief({
    required this.prompt,
    required this.totalAreaM2,
    required this.rooms,
    this.footprint,
    this.floors = 1,
    this.houseType = 'apartment',
    this.plot,
  });

  final String prompt;
  final double totalAreaM2;
  final List<RoomSpec> rooms;
  final Footprint? footprint;
  final int floors;
  final String houseType;
  final PlotPlan? plot;

  Map<String, dynamic> toJson() {
    return {
      'prompt': prompt,
      'totalAreaM2': totalAreaM2,
      'rooms': rooms.map((room) => room.toJson()).toList(),
      'footprint': footprint?.toJson(),
      'floors': floors,
      'houseType': houseType,
      'plot': plot?.toJson(),
    };
  }

  factory PlanBrief.fromJson(Map<String, dynamic> json) {
    final rawRooms = json['rooms'] as List<dynamic>? ?? [];
    return PlanBrief(
      prompt: json['prompt'] as String? ?? '',
      totalAreaM2: (json['totalAreaM2'] as num?)?.toDouble() ?? 0,
      rooms: rawRooms
          .map((item) => RoomSpec.fromJson(item as Map<String, dynamic>))
          .toList(),
      footprint: json['footprint'] == null
          ? null
          : Footprint.fromJson(json['footprint'] as Map<String, dynamic>),
      floors: json['floors'] as int? ?? 1,
      houseType: json['houseType'] as String? ?? 'apartment',
      plot: json['plot'] == null
          ? null
          : PlotPlan.fromJson(json['plot'] as Map<String, dynamic>),
    );
  }
}

class PlanRoom {
  PlanRoom({
    required this.id,
    required this.name,
    required this.type,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final String id;
  String name;
  String type;
  double x;
  double y;
  double width;
  double height;

  double get areaM2 => width * height;
  double get right => x + width;
  double get bottom => y + height;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'x': x,
      'y': y,
      'width': width,
      'height': height,
    };
  }

  factory PlanRoom.fromJson(Map<String, dynamic> json) {
    return PlanRoom(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      width: (json['width'] as num).toDouble(),
      height: (json['height'] as num).toDouble(),
    );
  }

  PlanRoom copy() {
    return PlanRoom(
      id: id,
      name: name,
      type: type,
      x: x,
      y: y,
      width: width,
      height: height,
    );
  }
}

class PlanDoor {
  PlanDoor({
    required this.id,
    required this.fromRoomId,
    required this.toRoomId,
    required this.x,
    required this.y,
    required this.width,
    required this.horizontal,
  });

  final String id;
  final String fromRoomId;
  final String toRoomId;
  final double x;
  final double y;
  final double width;
  final bool horizontal;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fromRoomId': fromRoomId,
      'toRoomId': toRoomId,
      'x': x,
      'y': y,
      'width': width,
      'horizontal': horizontal,
    };
  }

  factory PlanDoor.fromJson(Map<String, dynamic> json) {
    return PlanDoor(
      id: json['id'] as String,
      fromRoomId: json['fromRoomId'] as String? ?? '',
      toRoomId: json['toRoomId'] as String? ?? '',
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      width: (json['width'] as num).toDouble(),
      horizontal: json['horizontal'] as bool? ?? true,
    );
  }
}

class PlanWindow {
  PlanWindow({
    required this.id,
    required this.roomId,
    required this.x,
    required this.y,
    required this.width,
    required this.horizontal,
  });

  final String id;
  final String roomId;
  final double x;
  final double y;
  final double width;
  final bool horizontal;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'roomId': roomId,
      'x': x,
      'y': y,
      'width': width,
      'horizontal': horizontal,
    };
  }

  factory PlanWindow.fromJson(Map<String, dynamic> json) {
    return PlanWindow(
      id: json['id'] as String,
      roomId: json['roomId'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      width: (json['width'] as num).toDouble(),
      horizontal: json['horizontal'] as bool? ?? true,
    );
  }
}

class PlanIssue {
  PlanIssue({required this.level, required this.message});

  final String level;
  final String message;
}

class FloorPlan {
  FloorPlan({
    required this.id,
    required this.title,
    required this.widthM,
    required this.heightM,
    required this.rooms,
    required this.doors,
    required this.windows,
    required this.source,
    required this.notes,
    Footprint? footprint,
    this.floorNumber = 1,
    this.variantIndex = 0,
  }) : footprint = footprint ?? Footprint.rectangle(widthM, heightM);

  final String id;
  String title;
  double widthM;
  double heightM;
  List<PlanRoom> rooms;
  List<PlanDoor> doors;
  List<PlanWindow> windows;
  String source;
  List<String> notes;
  Footprint footprint;
  int floorNumber;
  int variantIndex;

  double get roomsAreaM2 {
    double sum = 0;
    for (final room in rooms) {
      sum += room.areaM2;
    }
    return sum;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'widthM': widthM,
      'heightM': heightM,
      'rooms': rooms.map((room) => room.toJson()).toList(),
      'doors': doors.map((door) => door.toJson()).toList(),
      'windows': windows.map((window) => window.toJson()).toList(),
      'source': source,
      'notes': notes,
      'footprint': footprint.toJson(),
      'floorNumber': floorNumber,
      'variantIndex': variantIndex,
    };
  }

  factory FloorPlan.fromJson(Map<String, dynamic> json) {
    return FloorPlan(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Планировка',
      widthM: (json['widthM'] as num).toDouble(),
      heightM: (json['heightM'] as num).toDouble(),
      rooms: (json['rooms'] as List<dynamic>)
          .map((item) => PlanRoom.fromJson(item as Map<String, dynamic>))
          .toList(),
      doors: (json['doors'] as List<dynamic>? ?? [])
          .map((item) => PlanDoor.fromJson(item as Map<String, dynamic>))
          .toList(),
      windows: (json['windows'] as List<dynamic>? ?? [])
          .map((item) => PlanWindow.fromJson(item as Map<String, dynamic>))
          .toList(),
      source: json['source'] as String? ?? 'local',
      notes: (json['notes'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .toList(),
      footprint: json['footprint'] == null
          ? Footprint.rectangle(
              (json['widthM'] as num).toDouble(),
              (json['heightM'] as num).toDouble(),
            )
          : Footprint.fromJson(json['footprint'] as Map<String, dynamic>),
      floorNumber: json['floorNumber'] as int? ?? 1,
      variantIndex: json['variantIndex'] as int? ?? 0,
    );
  }

  FloorPlan copy() {
    return FloorPlan(
      id: id,
      title: title,
      widthM: widthM,
      heightM: heightM,
      rooms: rooms.map((room) => room.copy()).toList(),
      doors: List<PlanDoor>.from(doors),
      windows: List<PlanWindow>.from(windows),
      source: source,
      notes: List<String>.from(notes),
      footprint: footprint.copy(),
      floorNumber: floorNumber,
      variantIndex: variantIndex,
    );
  }
}

class SavedProject {
  SavedProject({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.brief,
    required this.plan,
    List<FloorPlan>? floors,
  }) : floors = floors ?? [plan];

  final String id;
  String title;
  DateTime updatedAt;
  PlanBrief brief;
  FloorPlan plan;
  List<FloorPlan> floors;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'updatedAt': updatedAt.toIso8601String(),
      'brief': brief.toJson(),
      'plan': plan.toJson(),
      'floors': floors.map((item) => item.toJson()).toList(),
    };
  }

  factory SavedProject.fromJson(Map<String, dynamic> json) {
    final plan = FloorPlan.fromJson(json['plan'] as Map<String, dynamic>);
    final rawFloors = json['floors'] as List<dynamic>?;
    final floors = rawFloors == null || rawFloors.isEmpty
        ? [plan]
        : rawFloors
              .map((item) => FloorPlan.fromJson(item as Map<String, dynamic>))
              .toList();
    return SavedProject(
      id: json['id'] as String,
      title: json['title'] as String,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      brief: PlanBrief.fromJson(json['brief'] as Map<String, dynamic>),
      plan: floors.first,
      floors: floors,
    );
  }
}

String roomTypeLabel(String type) {
  if (type == 'living') {
    return 'Гостиная';
  }
  if (type == 'kitchen') {
    return 'Кухня';
  }
  if (type == 'dining') {
    return 'Столовая';
  }
  if (type == 'bedroom') {
    return 'Спальня';
  }
  if (type == 'bathroom') {
    return 'Санузел';
  }
  if (type == 'hall') {
    return 'Прихожая';
  }
  if (type == 'office') {
    return 'Кабинет';
  }
  if (type == 'storage') {
    return 'Кладовая';
  }
  if (type == 'stairs') {
    return 'Лестница';
  }
  return 'Комната';
}

double minAreaForType(String type) {
  if (type == 'living') {
    return 12;
  }
  if (type == 'kitchen') {
    return 6;
  }
  if (type == 'dining') {
    return 8;
  }
  if (type == 'bedroom') {
    return 8;
  }
  if (type == 'bathroom') {
    return 3;
  }
  if (type == 'hall') {
    return 3;
  }
  if (type == 'office') {
    return 6;
  }
  if (type == 'storage') {
    return 1.5;
  }
  if (type == 'stairs') {
    return 3;
  }
  return 4;
}

double minSideForType(String type) {
  if (type == 'hall') {
    return 1.2;
  }
  if (type == 'bathroom') {
    return 1.5;
  }
  if (type == 'storage') {
    return 1.0;
  }
  if (type == 'stairs') {
    return 1.2;
  }
  return 2.2;
}

bool isHabitable(String type) {
  return type == 'living' ||
      type == 'bedroom' ||
      type == 'office' ||
      type == 'dining' ||
      type == 'kitchen';
}
