import 'dart:math';

import '../models/floor_plan.dart';
import 'floor_program.dart';
import 'geometry.dart';
import 'plan_openings.dart';
import 'polygon_packer.dart';

class PlanGenerator {
  List<FloorPlan> generateLocalVariants(PlanBrief brief) {
    final plans = <FloorPlan>[];
    for (var variantIndex = 0; variantIndex < 3; variantIndex++) {
      plans.addAll(generateHouseVariant(brief, variantIndex));
    }
    return plans;
  }

  List<FloorPlan> generateHouseVariant(PlanBrief brief, int variantIndex) {
    final floors = <FloorPlan>[];
    PlanRoom? stairs;
    Footprint? sharedFootprint = brief.footprint;

    for (var floorNumber = 1; floorNumber <= brief.floors; floorNumber++) {
      final floorBrief = briefForFloor(brief, floorNumber);
      late FloorPlan plan;
      if (floorNumber == 1) {
        plan = generateLocalPlan(floorBrief, variantIndex);
        stairs = findStairs(plan);
        if (brief.floors > 1 && stairs == null) {
          stairs = _fallbackStairs(plan);
          plan.rooms.add(stairs);
        }
        if (stairs != null) {
          stairs.x = _snapMeter(stairs.x);
          stairs.y = _snapMeter(stairs.y);
          stairs.width = _snapMeter(stairs.width);
          stairs.height = _snapMeter(stairs.height);
          rebuildOpenings(plan);
        }
        sharedFootprint = plan.footprint;
      } else {
        plan = _generateUpperFloor(
          floorBrief,
          variantIndex,
          floorNumber,
          stairs,
          sharedFootprint,
        );
      }
      plan.floorNumber = floorNumber;
      plan.variantIndex = variantIndex;
      if (brief.floors > 1) {
        plan.title = '${plan.title}, $floorNumber этаж';
      }
      floors.add(plan);
    }
    return floors;
  }

  FloorPlan generateLocalPlan(PlanBrief brief, int variantIndex) {
    if (brief.footprint != null && brief.footprint!.points.length >= 3) {
      return _generateInsideFootprint(brief, variantIndex);
    }

    final rooms = <RoomSpec>[];
    for (final room in brief.rooms) {
      rooms.add(room);
    }
    if (rooms.where((room) => room.type == 'hall').isEmpty) {
      rooms.insert(
        0,
        RoomSpec(type: 'hall', name: 'Прихожая', targetAreaM2: 5),
      );
    }

    final contentRooms = rooms.where((room) => room.type != 'hall').toList();
    _sortRooms(contentRooms, variantIndex);

    final columns = _splitColumns(contentRooms);
    final footprint = _footprintForProgram(
      areaM2: brief.totalAreaM2,
      columns: columns,
      variantIndex: variantIndex,
    );

    const hallHeight = 1.5;
    const corridorWidth = 1.4;
    final corridorOnRight = variantIndex == 1;
    final contentHeight = footprint.height - hallHeight;
    final contentWidth = footprint.width - corridorWidth;
    final columnWidth = columns.length == 1 ? contentWidth : contentWidth / 2;
    final corridorX = columns.length == 2
        ? columnWidth
        : (corridorOnRight ? footprint.width - corridorWidth : 0.0);

    final planRooms = <PlanRoom>[
      PlanRoom(
        id: 'hall',
        name: 'Прихожая',
        type: 'hall',
        x: 0,
        y: footprint.height - hallHeight,
        width: footprint.width,
        height: hallHeight,
      ),
      PlanRoom(
        id: 'corridor',
        name: 'Коридор',
        type: 'hall',
        x: corridorX,
        y: 0,
        width: corridorWidth,
        height: contentHeight,
      ),
    ];

    for (var columnIndex = 0; columnIndex < columns.length; columnIndex++) {
      final columnRooms = columns[columnIndex];
      final heights = _fillHeights(columnRooms, contentHeight);
      final columnX = columns.length == 2
          ? (columnIndex == 0 ? 0.0 : columnWidth + corridorWidth)
          : (corridorOnRight ? 0.0 : corridorWidth);
      var currentY = 0.0;
      for (var i = 0; i < columnRooms.length; i++) {
        final spec = columnRooms[i];
        final bandHeight = heights[i];
        planRooms.add(
          PlanRoom(
            id: '${spec.type}_${columnIndex}_$i',
            name: spec.name,
            type: spec.type,
            x: columnX,
            y: currentY,
            width: columnWidth,
            height: bandHeight,
          ),
        );
        currentY += bandHeight;
      }
    }

    final title = variantIndex == 0
        ? 'Вариант A: общая зона ближе ко входу'
        : variantIndex == 1
        ? 'Вариант B: зеркальная схема'
        : 'Вариант C: спальни ближе ко входу';

    final plan = FloorPlan(
      id: 'local_$variantIndex',
      title: title,
      widthM: footprint.width,
      heightM: footprint.height,
      rooms: planRooms,
      doors: [],
      windows: [],
      source: 'local',
      notes: [
        'Концептуальная схема для обсуждения, не рабочий проект.',
        'Площадь дома: ${brief.totalAreaM2.toStringAsFixed(0)} м².',
      ],
      footprint: Footprint.rectangle(footprint.width, footprint.height),
    );
    rebuildOpenings(plan);
    return plan;
  }

  FloorPlan _generateInsideFootprint(PlanBrief brief, int variantIndex) {
    final footprint = normalizeFootprint(brief.footprint!);
    final bounds = polygonBounds(footprint.points);
    final rooms = <RoomSpec>[];
    for (final room in brief.rooms) {
      rooms.add(room);
    }
    _sortRooms(rooms, variantIndex);

    final packer = PolygonPacker(footprint: footprint);
    final packed = packer.pack(rooms, variantIndex);
    final planRooms = <PlanRoom>[];
    for (var i = 0; i < packed.length; i++) {
      final item = packed[i];
      planRooms.add(
        PlanRoom(
          id: '${item.spec.type}_$i',
          name: item.spec.name,
          type: item.spec.type,
          x: item.x,
          y: item.y,
          width: item.width,
          height: item.height,
        ),
      );
    }

    final title = variantIndex == 0
        ? 'Вариант A: вход снизу контура'
        : variantIndex == 1
        ? 'Вариант B: вход слева контура'
        : 'Вариант C: другая очередь комнат';

    final plan = FloorPlan(
      id: 'local_$variantIndex',
      title: title,
      widthM: bounds.width,
      heightM: bounds.height,
      rooms: planRooms,
      doors: [],
      windows: [],
      source: 'local',
      notes: [
        'Комнаты вписаны в нарисованный контур с реальными размерами.',
        'Площадь контура: ${polygonArea(footprint.points).toStringAsFixed(1)} м².',
      ],
      footprint: footprint,
    );
    rebuildOpenings(plan);
    return plan;
  }

  FloorPlan _generateUpperFloor(
    PlanBrief brief,
    int variantIndex,
    int floorNumber,
    PlanRoom? stairs,
    Footprint? sharedFootprint,
  ) {
    final footprint =
        sharedFootprint != null && sharedFootprint.points.length >= 3
        ? normalizeFootprint(sharedFootprint)
        : Footprint.rectangle(10, 10);
    final bounds = polygonBounds(footprint.points);
    final packer = PolygonPacker(footprint: footprint);
    final packed = packer.pack(
      brief.rooms,
      variantIndex,
      reservedStairs: stairs,
      upperFloor: true,
    );
    final planRooms = <PlanRoom>[];
    for (var i = 0; i < packed.length; i++) {
      final item = packed[i];
      planRooms.add(
        PlanRoom(
          id: '${item.spec.type}_${floorNumber}_$i',
          name: item.spec.name,
          type: item.spec.type,
          x: item.x,
          y: item.y,
          width: item.width,
          height: item.height,
        ),
      );
    }

    final plan = FloorPlan(
      id: 'local_${variantIndex}_$floorNumber',
      title: variantIndex == 0
          ? 'Вариант A'
          : variantIndex == 1
          ? 'Вариант B'
          : 'Вариант C',
      widthM: bounds.width,
      heightM: bounds.height,
      rooms: planRooms,
      doors: [],
      windows: [],
      source: 'local',
      notes: [
        'Верхний этаж с лестницей в том же месте, что и ниже.',
        'Площадь контура: ${polygonArea(footprint.points).toStringAsFixed(1)} м².',
      ],
      footprint: footprint,
      floorNumber: floorNumber,
      variantIndex: variantIndex,
    );
    rebuildOpenings(plan);
    return plan;
  }

  double _snapMeter(double value) {
    return (value / 0.4).round() * 0.4;
  }

  PlanRoom _fallbackStairs(FloorPlan plan) {
    final bounds = polygonBounds(plan.footprint.points);
    return PlanRoom(
      id: 'stairs_fallback',
      name: 'Лестница',
      type: 'stairs',
      x: bounds.minX + 0.4,
      y: bounds.minY + 0.4,
      width: 1.4,
      height: 3.0,
    );
  }

  FloorPlan? planFromAiJson(
    Map<String, dynamic> json,
    PlanBrief brief,
    int variantIndex,
  ) {
    try {
      final width = (json['widthM'] as num?)?.toDouble();
      final height = (json['heightM'] as num?)?.toDouble();
      final rawRooms = json['rooms'] as List<dynamic>?;
      if (width == null ||
          height == null ||
          rawRooms == null ||
          rawRooms.isEmpty) {
        return null;
      }

      final rooms = <PlanRoom>[];
      for (var i = 0; i < rawRooms.length; i++) {
        final item = rawRooms[i] as Map<String, dynamic>;
        final type = (item['type'] as String? ?? 'living').toLowerCase();
        rooms.add(
          PlanRoom(
            id: item['id'] as String? ?? 'room_$i',
            name: item['name'] as String? ?? roomTypeLabel(type),
            type: type,
            x: (item['x'] as num).toDouble(),
            y: (item['y'] as num).toDouble(),
            width: (item['width'] as num).toDouble(),
            height: (item['height'] as num).toDouble(),
          ),
        );
      }

      final plan = FloorPlan(
        id: 'ai_$variantIndex',
        title: json['title'] as String? ?? 'Вариант ИИ ${variantIndex + 1}',
        widthM: width,
        heightM: height,
        rooms: rooms,
        doors: [],
        windows: [],
        source: 'ai',
        notes: [
          'Черновик ИИ после проверки геометрии.',
          'Концепт, не замена проекту архитектора.',
        ],
        footprint: brief.footprint == null
            ? Footprint.rectangle(width, height)
            : normalizeFootprint(brief.footprint!),
        floorNumber: json['floorNumber'] as int? ?? 1,
        variantIndex: variantIndex,
      );
      rebuildOpenings(plan);
      return plan;
    } catch (_) {
      return null;
    }
  }

  List<List<RoomSpec>> _splitColumns(List<RoomSpec> rooms) {
    if (rooms.length <= 3) {
      return [rooms];
    }
    final left = <RoomSpec>[];
    final right = <RoomSpec>[];
    for (var i = 0; i < rooms.length; i++) {
      if (i.isEven) {
        left.add(rooms[i]);
      } else {
        right.add(rooms[i]);
      }
    }
    return [left, right];
  }

  _Footprint _footprintForProgram({
    required double areaM2,
    required List<List<RoomSpec>> columns,
    required int variantIndex,
  }) {
    final safeArea = areaM2 < 28 ? 28.0 : areaM2;
    const hallHeight = 1.5;
    const corridorWidth = 1.4;

    var minContentHeight = 0.0;
    var minColumnWidth = 2.4;
    for (final column in columns) {
      var columnMinHeight = 0.0;
      for (final room in column) {
        columnMinHeight += minSideForType(room.type);
        final side = minSideForType(room.type);
        if (side > minColumnWidth) {
          minColumnWidth = side;
        }
      }
      if (columnMinHeight > minContentHeight) {
        minContentHeight = columnMinHeight;
      }
    }

    final minWidth = corridorWidth + minColumnWidth * columns.length;
    final minHeight = hallHeight + minContentHeight;

    var ratio = 1.2;
    if (variantIndex == 1) {
      ratio = 1.0;
    }
    if (variantIndex == 2) {
      ratio = 1.4;
    }

    var width = sqrt(safeArea * ratio);
    var height = safeArea / width;
    if (width < minWidth) {
      width = minWidth;
      height = safeArea / width;
    }
    if (height < minHeight) {
      height = minHeight;
      width = safeArea / height;
      if (width < minWidth) {
        width = minWidth;
        height = max(minHeight, safeArea / width);
      }
    }

    return _Footprint(width: width, height: height);
  }

  void _sortRooms(List<RoomSpec> rooms, int variantIndex) {
    int rank(String type) {
      if (variantIndex == 2) {
        if (type == 'bedroom') {
          return 1;
        }
        if (type == 'office') {
          return 2;
        }
        if (type == 'bathroom') {
          return 3;
        }
        if (type == 'kitchen') {
          return 4;
        }
        if (type == 'dining') {
          return 5;
        }
        if (type == 'living') {
          return 6;
        }
        return 7;
      }
      if (type == 'kitchen') {
        return 1;
      }
      if (type == 'bathroom') {
        return 2;
      }
      if (type == 'dining') {
        return 3;
      }
      if (type == 'living') {
        return 4;
      }
      if (type == 'office') {
        return 5;
      }
      if (type == 'bedroom') {
        return 6;
      }
      if (type == 'stairs') {
        return 2;
      }
      return 7;
    }

    rooms.sort((a, b) => rank(a.type).compareTo(rank(b.type)));
  }

  List<double> _fillHeights(List<RoomSpec> rooms, double contentHeight) {
    if (rooms.isEmpty) {
      return [];
    }

    final mins = <double>[];
    final weights = <double>[];
    var minSum = 0.0;
    var weightSum = 0.0;
    for (final room in rooms) {
      final minSide = minSideForType(room.type);
      mins.add(minSide);
      minSum += minSide;
      final weight = room.targetAreaM2 < 1 ? 1.0 : room.targetAreaM2;
      weights.add(weight);
      weightSum += weight;
    }

    final heights = <double>[];
    if (minSum >= contentHeight) {
      var used = 0.0;
      for (var i = 0; i < rooms.length; i++) {
        if (i == rooms.length - 1) {
          heights.add(contentHeight - used);
        } else {
          final value = contentHeight * (mins[i] / minSum);
          heights.add(value);
          used += value;
        }
      }
      return heights;
    }

    final leftover = contentHeight - minSum;
    var used = 0.0;
    for (var i = 0; i < rooms.length; i++) {
      if (i == rooms.length - 1) {
        heights.add(contentHeight - used);
      } else {
        final value = mins[i] + leftover * (weights[i] / weightSum);
        heights.add(value);
        used += value;
      }
    }
    return heights;
  }
}

class _Footprint {
  _Footprint({required this.width, required this.height});

  final double width;
  final double height;
}
