import 'package:domplan/engine/brief_parser.dart';
import 'package:domplan/engine/footprint_math.dart';
import 'package:domplan/engine/geometry.dart';
import 'package:domplan/engine/plan_generator.dart';
import 'package:domplan/engine/plan_validator.dart';
import 'package:domplan/engine/plot_layout.dart';
import 'package:domplan/models/floor_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parser reads area and rooms from a Russian prompt', () {
    final brief = BriefParser().parse(
      prompt: 'Дом 120 м2, 3 спальни, 2 санузла, кабинет',
    );

    expect(brief.totalAreaM2, 120);
    expect(brief.rooms.where((room) => room.type == 'bedroom').length, 3);
    expect(brief.rooms.where((room) => room.type == 'bathroom').length, 2);
    expect(brief.rooms.any((room) => room.type == 'office'), isTrue);
  });

  test('parser reads floor count from a Russian prompt', () {
    final brief = BriefParser().parse(prompt: 'Двухэтажный дом, 3 спальни');
    expect(brief.floors, 2);
  });

  test('local generator builds measurable plans without overlaps', () {
    final brief = BriefParser().parse(
      prompt: 'Дом 110 м2',
      areaM2: 110,
      bedrooms: 3,
      bathrooms: 2,
    );
    final plans = PlanGenerator().generateLocalVariants(brief);
    final validator = PlanValidator();

    expect(plans.length, 3);
    for (final plan in plans) {
      expect(plan.rooms, isNotEmpty);
      expect(plan.doors, isNotEmpty);
      expect(plan.windows, isNotEmpty);

      for (var i = 0; i < plan.rooms.length; i++) {
        for (var j = i + 1; j < plan.rooms.length; j++) {
          expect(roomsOverlap(plan.rooms[i], plan.rooms[j]), isFalse);
        }
      }

      final issues = validator.validate(plan, brief);
      expect(validator.hasHardErrors(issues), isFalse);
    }
  });

  test('polygon area and edge length use real meters', () {
    final footprint = Footprint.rectangle(12, 10);
    expect(polygonArea(footprint.points), 120);
    expect(polygonEdgeLengths(footprint.points)[0], 12);

    setFootprintEdgeLength(footprint, 0, 15);
    expect(polygonEdgeLengths(footprint.points)[0], closeTo(15, 0.01));
  });

  test('generator places rooms inside an L-shaped contour', () {
    final footprint = lShapeFootprint();
    final brief = BriefParser().parse(
      prompt: 'Г-образный дом',
      areaM2: polygonArea(footprint.points),
      bedrooms: 2,
      bathrooms: 1,
      footprint: footprint,
    );
    final plan = PlanGenerator().generateLocalPlan(brief, 0);
    final validator = PlanValidator();

    expect(plan.rooms, isNotEmpty);
    for (final room in plan.rooms) {
      expect(roomInsideFootprint(room, plan.footprint), isTrue);
    }
    for (var i = 0; i < plan.rooms.length; i++) {
      for (var j = i + 1; j < plan.rooms.length; j++) {
        expect(roomsOverlap(plan.rooms[i], plan.rooms[j]), isFalse);
      }
    }
    expect(validator.hasHardErrors(validator.validate(plan, brief)), isFalse);
  });

  test('generator builds aligned stairs for a two-storey house', () {
    final brief = BriefParser().parse(
      prompt: 'Двухэтажный дом, 3 спальни, 2 санузла',
      areaM2: 90,
      bedrooms: 3,
      bathrooms: 2,
      floors: 2,
    );
    final plans = PlanGenerator().generateHouseVariant(brief, 0);
    expect(plans.length, 2);
    expect(plans[0].rooms.any((room) => room.type == 'stairs'), isTrue);
    expect(plans[1].rooms.any((room) => room.type == 'stairs'), isTrue);
    expect(plans[1].rooms.any((room) => room.type == 'bedroom'), isTrue);

    final firstStairs = plans[0].rooms.firstWhere(
      (room) => room.type == 'stairs',
    );
    final secondStairs = plans[1].rooms.firstWhere(
      (room) => room.type == 'stairs',
    );
    expect(secondStairs.x, closeTo(firstStairs.x, 0.05));
    expect(secondStairs.y, closeTo(firstStairs.y, 0.05));
  });

  test('private plot places house yard garden and garage', () {
    final result = buildPrivatePlot(
      houseFootprint: Footprint.rectangle(10, 12),
      plotWidthM: 20,
      plotHeightM: 30,
      hasYard: true,
      hasGarden: true,
      hasGarage: true,
      yardAreaM2: 40,
      gardenAreaM2: 30,
      garageAreaM2: 18,
    );

    expect(result.error, isNull);
    expect(result.plot, isNotNull);
    expect(result.plot!.zones.any((zone) => zone.type == 'house'), isTrue);
    expect(result.plot!.zones.any((zone) => zone.type == 'yard'), isTrue);
    expect(result.plot!.zones.any((zone) => zone.type == 'garden'), isTrue);
    expect(result.plot!.zones.any((zone) => zone.type == 'garage'), isTrue);
  });
}
