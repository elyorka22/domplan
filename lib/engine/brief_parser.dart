import '../models/floor_plan.dart';
import 'floor_program.dart';

class BriefParser {
  PlanBrief parse({
    required String prompt,
    double? areaM2,
    int? bedrooms,
    int? bathrooms,
    bool? hasOffice,
    bool? hasDining,
    Footprint? footprint,
    int? floors,
    String? houseType,
    PlotPlan? plot,
  }) {
    final text = prompt.toLowerCase();
    final parsedArea = areaM2 ?? _readArea(text) ?? 90;
    final parsedFloors = clampFloorCount(floors ?? _readFloors(text) ?? 1);
    final parsedBedrooms =
        bedrooms ??
        _readCount(text, ['спальн']) ??
        _defaultBedrooms(parsedArea);
    final parsedBathrooms =
        bathrooms ??
        _readCount(text, ['сануз', 'ванн', 'туалет', 'с/у']) ??
        _defaultBathrooms(parsedBedrooms);
    final office = hasOffice ?? text.contains('кабинет');
    final dining = hasDining ?? text.contains('столов');

    final rooms = buildRoomProgram(
      areaM2: parsedArea,
      bedrooms: parsedBedrooms,
      bathrooms: parsedBathrooms,
      hasOffice: office,
      hasDining: dining,
    );

    return PlanBrief(
      prompt: prompt.trim(),
      totalAreaM2: parsedArea,
      rooms: rooms,
      footprint: footprint,
      floors: parsedFloors,
      houseType: houseType ?? 'apartment',
      plot: plot,
    );
  }

  List<RoomSpec> buildRoomProgram({
    required double areaM2,
    required int bedrooms,
    required int bathrooms,
    required bool hasOffice,
    required bool hasDining,
  }) {
    final rooms = <RoomSpec>[
      RoomSpec(type: 'hall', name: 'Прихожая', targetAreaM2: 5),
      RoomSpec(type: 'living', name: 'Гостиная', targetAreaM2: areaM2 * 0.22),
      RoomSpec(type: 'kitchen', name: 'Кухня', targetAreaM2: areaM2 * 0.12),
    ];

    if (hasDining) {
      rooms.add(
        RoomSpec(type: 'dining', name: 'Столовая', targetAreaM2: areaM2 * 0.1),
      );
    }
    if (hasOffice) {
      rooms.add(RoomSpec(type: 'office', name: 'Кабинет', targetAreaM2: 9));
    }

    final safeBathrooms = bathrooms < 1 ? 1 : bathrooms;
    for (var i = 0; i < safeBathrooms; i++) {
      final name = safeBathrooms == 1 ? 'Санузел' : 'Санузел ${i + 1}';
      rooms.add(RoomSpec(type: 'bathroom', name: name, targetAreaM2: 4.2));
    }

    final safeBedrooms = bedrooms < 0 ? 0 : bedrooms;
    for (var i = 0; i < safeBedrooms; i++) {
      final name = safeBedrooms == 1 ? 'Спальня' : 'Спальня ${i + 1}';
      final target = i == 0 ? 14.0 : 11.0;
      rooms.add(RoomSpec(type: 'bedroom', name: name, targetAreaM2: target));
    }

    return rooms;
  }

  double? _readArea(String text) {
    final match = RegExp(
      r'(\d+[.,]?\d*)\s*(м2|м²|кв\.?\s*м|m2|sq)',
    ).firstMatch(text);
    if (match != null) {
      return double.tryParse(match.group(1)!.replaceAll(',', '.'));
    }
    final onlyNumber = RegExp(r'площад[а-я]*\s*(\d+[.,]?\d*)').firstMatch(text);
    if (onlyNumber != null) {
      return double.tryParse(onlyNumber.group(1)!.replaceAll(',', '.'));
    }
    return null;
  }

  int? _readFloors(String text) {
    if (text.contains('двухэтаж') || text.contains('2 этаж')) {
      return 2;
    }
    if (text.contains('трехэтаж') ||
        text.contains('трёхэтаж') ||
        text.contains('3 этаж')) {
      return 3;
    }
    final match = RegExp(r'(\d+)\s*этаж').firstMatch(text);
    if (match != null) {
      return int.tryParse(match.group(1)!);
    }
    return null;
  }

  int? _readCount(String text, List<String> keys) {
    for (final key in keys) {
      final before = RegExp('(\\d+)\\s*$key').firstMatch(text);
      if (before != null) {
        return int.tryParse(before.group(1)!);
      }
    }
    for (final key in keys) {
      if (text.contains(key)) {
        return 1;
      }
    }
    return null;
  }

  int _defaultBedrooms(double area) {
    if (area < 45) {
      return 0;
    }
    if (area < 70) {
      return 1;
    }
    if (area < 100) {
      return 2;
    }
    if (area < 140) {
      return 3;
    }
    return 4;
  }

  int _defaultBathrooms(int bedrooms) {
    if (bedrooms >= 3) {
      return 2;
    }
    return 1;
  }
}
