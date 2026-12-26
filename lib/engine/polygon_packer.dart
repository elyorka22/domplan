import '../models/floor_plan.dart';
import 'geometry.dart';

class PackedRoom {
  PackedRoom({
    required this.spec,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final RoomSpec spec;
  final double x;
  final double y;
  final double width;
  final double height;
}

class PolygonPacker {
  PolygonPacker({required this.footprint, this.cell = 0.4});

  final Footprint footprint;
  final double cell;

  late final Bounds bounds;
  late final int cols;
  late final int rows;
  late final List<List<bool>> inside;
  late final List<List<bool>> occupied;

  void buildGrid() {
    bounds = polygonBounds(footprint.points);
    cols = (bounds.width / cell).ceil() + 1;
    rows = (bounds.height / cell).ceil() + 1;
    inside = [];
    occupied = [];
    for (var row = 0; row < rows; row++) {
      final insideRow = <bool>[];
      final occupiedRow = <bool>[];
      for (var col = 0; col < cols; col++) {
        final x = bounds.minX + (col + 0.5) * cell;
        final y = bounds.minY + (row + 0.5) * cell;
        insideRow.add(pointInPolygon(x, y, footprint.points));
        occupiedRow.add(false);
      }
      inside.add(insideRow);
      occupied.add(occupiedRow);
    }
  }

  List<PackedRoom> pack(
    List<RoomSpec> rooms,
    int variantIndex, {
    PlanRoom? reservedStairs,
    bool upperFloor = false,
  }) {
    buildGrid();
    final placed = <PackedRoom>[];

    PackedRoom? stairs;
    if (reservedStairs != null) {
      stairs = PackedRoom(
        spec: RoomSpec(
          type: 'stairs',
          name: reservedStairs.name,
          targetAreaM2: reservedStairs.areaM2,
        ),
        x: _snapToCell(reservedStairs.x),
        y: _snapToCell(reservedStairs.y),
        width: _snapToCell(reservedStairs.width),
        height: _snapToCell(reservedStairs.height),
      );
      _occupyRect(stairs.x, stairs.y, stairs.width, stairs.height);
      placed.add(stairs);
    }

    PackedRoom? hall;
    if (upperFloor) {
      hall = _placeBestRoom(
        RoomSpec(type: 'hall', name: 'Холл', targetAreaM2: 4),
        placed,
        mustTouch: stairs,
      );
    } else {
      hall = _placeHall(variantIndex);
    }
    if (hall != null) {
      placed.add(hall);
    }
    final corridor = _placeCorridor(hall ?? stairs, variantIndex);
    if (corridor != null) {
      placed.add(corridor);
    }

    for (final spec in rooms) {
      if (spec.type == 'hall') {
        continue;
      }
      if (spec.type == 'stairs' && reservedStairs != null) {
        continue;
      }
      final packed = _placeBestRoom(spec, placed);
      if (packed != null) {
        placed.add(packed);
      }
    }
    _expandRooms(placed);
    return placed;
  }

  void _expandRooms(List<PackedRoom> placed) {
    var grew = true;
    while (grew) {
      grew = false;
      for (var i = 0; i < placed.length; i++) {
        final room = placed[i];
        if (room.spec.type == 'stairs') {
          continue;
        }
        final grown = _growOnce(room);
        if (grown != null) {
          placed[i] = grown;
          grew = true;
        }
      }
    }
  }

  PackedRoom? _growOnce(PackedRoom room) {
    final directions = [
      [1, 0],
      [0, 1],
      [-1, 0],
      [0, -1],
    ];
    for (final direction in directions) {
      final next = _tryGrow(room, direction[0], direction[1]);
      if (next != null) {
        return next;
      }
    }
    return null;
  }

  PackedRoom? _tryGrow(PackedRoom room, int dx, int dy) {
    var x = room.x;
    var y = room.y;
    var width = room.width;
    var height = room.height;
    if (dx == 1) {
      width += cell;
    } else if (dx == -1) {
      x -= cell;
      width += cell;
    } else if (dy == 1) {
      height += cell;
    } else {
      y -= cell;
      height += cell;
    }
    if (!_rectFreeOrOwned(x, y, width, height, room)) {
      return null;
    }
    _occupyRect(x, y, width, height);
    return PackedRoom(
      spec: room.spec,
      x: x,
      y: y,
      width: width,
      height: height,
    );
  }

  bool _rectFreeOrOwned(
    double x,
    double y,
    double width,
    double height,
    PackedRoom owner,
  ) {
    final startCol = ((x - bounds.minX) / cell).round();
    final startRow = ((y - bounds.minY) / cell).round();
    final widthCells = (width / cell).round();
    final heightCells = (height / cell).round();
    if (startCol < 0 || startRow < 0) {
      return false;
    }
    if (startRow + heightCells > rows || startCol + widthCells > cols) {
      return false;
    }
    final ownerCol = ((owner.x - bounds.minX) / cell).round();
    final ownerRow = ((owner.y - bounds.minY) / cell).round();
    final ownerW = (owner.width / cell).round();
    final ownerH = (owner.height / cell).round();
    for (var r = startRow; r < startRow + heightCells; r++) {
      for (var c = startCol; c < startCol + widthCells; c++) {
        final owned =
            c >= ownerCol &&
            c < ownerCol + ownerW &&
            r >= ownerRow &&
            r < ownerRow + ownerH;
        if (!inside[r][c]) {
          return false;
        }
        if (occupied[r][c] && !owned) {
          return false;
        }
      }
    }
    return true;
  }

  double _snapToCell(double value) {
    return (value / cell).round() * cell;
  }

  void _occupyRect(double x, double y, double width, double height) {
    final startCol = ((x - bounds.minX) / cell).round();
    final startRow = ((y - bounds.minY) / cell).round();
    final widthCells = (width / cell).round();
    final heightCells = (height / cell).round();
    for (var r = startRow; r < startRow + heightCells && r < rows; r++) {
      for (var c = startCol; c < startCol + widthCells && c < cols; c++) {
        if (r >= 0 && c >= 0) {
          occupied[r][c] = true;
        }
      }
    }
  }

  PackedRoom? _placeHall(int variantIndex) {
    final spec = RoomSpec(type: 'hall', name: 'Прихожая', targetAreaM2: 6);
    if (variantIndex == 1) {
      return _placeBestRoom(spec, [], preferLeft: true);
    }
    return _placeBestRoom(spec, [], preferBottom: true);
  }

  PackedRoom? _placeCorridor(PackedRoom? hall, int variantIndex) {
    final spec = RoomSpec(type: 'hall', name: 'Коридор', targetAreaM2: 8);
    return _placeBestRoom(
      spec,
      hall == null ? [] : [hall],
      preferCenter: variantIndex != 1,
      mustTouch: hall,
    );
  }

  PackedRoom? _placeBestRoom(
    RoomSpec spec,
    List<PackedRoom> placed, {
    bool preferBottom = false,
    bool preferLeft = false,
    bool preferCenter = false,
    PackedRoom? mustTouch,
  }) {
    PackedRoom? best;
    var bestScore = -999999.0;
    final minSide = minSideForType(spec.type);
    final minCells = (minSide / cell).ceil();
    final targetCells = (spec.targetAreaM2 / (cell * cell)).round();

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        if (!_free(row, col)) {
          continue;
        }
        final maxCells = 14;
        for (
          var heightCells = minCells;
          heightCells <= maxCells;
          heightCells++
        ) {
          for (
            var widthCells = minCells;
            widthCells <= maxCells;
            widthCells++
          ) {
            final areaCells = widthCells * heightCells;
            if (areaCells > targetCells + 18) {
              continue;
            }
            if (!_canPlace(row, col, widthCells, heightCells)) {
              continue;
            }
            final candidate = PackedRoom(
              spec: spec,
              x: bounds.minX + col * cell,
              y: bounds.minY + row * cell,
              width: widthCells * cell,
              height: heightCells * cell,
            );
            if (mustTouch != null && !_touches(candidate, mustTouch)) {
              continue;
            }
            if (placed.isNotEmpty &&
                mustTouch == null &&
                !_touchesAny(candidate, placed)) {
              continue;
            }
            var score = 0.0;
            final areaDiff = (widthCells * heightCells - targetCells)
                .abs()
                .toDouble();
            score -= areaDiff;
            if (_touchesAny(candidate, placed)) {
              score += 12;
            }
            if (_touchesExterior(candidate) && isHabitable(spec.type)) {
              score += 10;
            }
            if (preferBottom) {
              score += row.toDouble();
            }
            if (preferLeft) {
              score -= col.toDouble();
            }
            if (preferCenter) {
              score -= ((col + widthCells / 2) - cols / 2).abs();
            }
            if (spec.type == 'hall' && spec.name == 'Коридор') {
              final thin = widthCells < heightCells ? widthCells : heightCells;
              score -= (thin - 4).abs() * 2;
            }
            if (score > bestScore) {
              bestScore = score;
              best = candidate;
            }
          }
        }
      }
    }

    if (best == null && minCells > 3) {
      return _placeBestRoomRelaxed(spec, placed, mustTouch: mustTouch);
    }
    if (best != null) {
      _occupy(best);
    }
    return best;
  }

  PackedRoom? _placeBestRoomRelaxed(
    RoomSpec spec,
    List<PackedRoom> placed, {
    PackedRoom? mustTouch,
  }) {
    PackedRoom? best;
    var bestScore = -999999.0;
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        if (!_free(row, col)) {
          continue;
        }
        for (var heightCells = 3; heightCells <= 18; heightCells++) {
          for (var widthCells = 3; widthCells <= 18; widthCells++) {
            if (!_canPlace(row, col, widthCells, heightCells)) {
              continue;
            }
            final candidate = PackedRoom(
              spec: spec,
              x: bounds.minX + col * cell,
              y: bounds.minY + row * cell,
              width: widthCells * cell,
              height: heightCells * cell,
            );
            if (mustTouch != null && !_touches(candidate, mustTouch)) {
              continue;
            }
            if (placed.isNotEmpty &&
                mustTouch == null &&
                !_touchesAny(candidate, placed)) {
              continue;
            }
            final score = (widthCells * heightCells).toDouble();
            if (score > bestScore) {
              bestScore = score;
              best = candidate;
            }
          }
        }
      }
    }
    if (best != null) {
      _occupy(best);
    }
    return best;
  }

  bool _free(int row, int col) {
    return inside[row][col] && !occupied[row][col];
  }

  bool _canPlace(int row, int col, int widthCells, int heightCells) {
    if (row + heightCells > rows || col + widthCells > cols) {
      return false;
    }
    for (var r = row; r < row + heightCells; r++) {
      for (var c = col; c < col + widthCells; c++) {
        if (!_free(r, c)) {
          return false;
        }
      }
    }
    return true;
  }

  void _occupy(PackedRoom room) {
    final startCol = ((room.x - bounds.minX) / cell).round();
    final startRow = ((room.y - bounds.minY) / cell).round();
    final widthCells = (room.width / cell).round();
    final heightCells = (room.height / cell).round();
    for (var r = startRow; r < startRow + heightCells && r < rows; r++) {
      for (var c = startCol; c < startCol + widthCells && c < cols; c++) {
        if (r >= 0 && c >= 0) {
          occupied[r][c] = true;
        }
      }
    }
  }

  bool _touches(PackedRoom a, PackedRoom b) {
    final roomA = PlanRoom(
      id: 'a',
      name: a.spec.name,
      type: a.spec.type,
      x: a.x,
      y: a.y,
      width: a.width,
      height: a.height,
    );
    final roomB = PlanRoom(
      id: 'b',
      name: b.spec.name,
      type: b.spec.type,
      x: b.x,
      y: b.y,
      width: b.width,
      height: b.height,
    );
    return sharedWall(roomA, roomB) != null;
  }

  bool _touchesAny(PackedRoom room, List<PackedRoom> placed) {
    for (final other in placed) {
      if (_touches(room, other)) {
        return true;
      }
    }
    return false;
  }

  bool _touchesExterior(PackedRoom room) {
    final planRoom = PlanRoom(
      id: 'tmp',
      name: room.spec.name,
      type: room.spec.type,
      x: room.x,
      y: room.y,
      width: room.width,
      height: room.height,
    );
    return roomEdgeNearFootprint(
          planRoom,
          footprint,
          horizontal: true,
          startSide: true,
        ) ||
        roomEdgeNearFootprint(
          planRoom,
          footprint,
          horizontal: true,
          startSide: false,
        ) ||
        roomEdgeNearFootprint(
          planRoom,
          footprint,
          horizontal: false,
          startSide: true,
        ) ||
        roomEdgeNearFootprint(
          planRoom,
          footprint,
          horizontal: false,
          startSide: false,
        );
  }
}
