import 'dart:math';

import '../models/floor_plan.dart';
import 'geometry.dart';

class PlotLayoutResult {
  PlotLayoutResult({this.plot, this.error});

  final PlotPlan? plot;
  final String? error;
}

PlotLayoutResult buildPrivatePlot({
  required Footprint houseFootprint,
  required double plotWidthM,
  required double plotHeightM,
  required bool hasYard,
  required bool hasGarden,
  required bool hasGarage,
  required double yardAreaM2,
  required double gardenAreaM2,
  required double garageAreaM2,
}) {
  if (plotWidthM < 8 || plotHeightM < 10) {
    return PlotLayoutResult(
      error: 'Участок слишком маленький. Нужно хотя бы 8 × 10 м.',
    );
  }

  final bounds = polygonBounds(houseFootprint.points);
  if (bounds.width + 1 > plotWidthM || bounds.height + 1 > plotHeightM) {
    return PlotLayoutResult(
      error:
          'Дом не помещается на участок. Увеличьте ширину или длину участка.',
    );
  }

  final zones = <PlotZone>[];
  final houseX = (plotWidthM - bounds.width) / 2;
  var houseY = plotHeightM - bounds.height - 1.5;
  if (houseY < 1) {
    houseY = 1;
  }

  zones.add(
    PlotZone(
      type: 'house',
      name: 'Дом',
      x: houseX,
      y: houseY,
      width: bounds.width,
      height: bounds.height,
    ),
  );

  if (hasGarage) {
    final garageHeight = 3.5;
    var garageWidth = garageAreaM2 / garageHeight;
    if (garageWidth < 3) {
      garageWidth = 3;
    }
    if (garageWidth > plotWidthM - 1) {
      garageWidth = plotWidthM - 1;
    }
    var garageX = houseX + bounds.width + 0.6;
    if (garageX + garageWidth > plotWidthM - 0.4) {
      garageX = houseX - garageWidth - 0.6;
    }
    if (garageX < 0.4) {
      garageX = 0.4;
    }
    zones.add(
      PlotZone(
        type: 'garage',
        name: 'Гараж',
        x: garageX,
        y: plotHeightM - garageHeight - 0.4,
        width: garageWidth,
        height: garageHeight,
      ),
    );
  }

  if (hasGarden) {
    var gardenHeight = gardenAreaM2 / plotWidthM;
    if (gardenHeight < 2) {
      gardenHeight = 2;
    }
    final maxGardenHeight = houseY - 0.8;
    if (gardenHeight > maxGardenHeight) {
      gardenHeight = maxGardenHeight;
    }
    if (gardenHeight >= 2) {
      zones.add(
        PlotZone(
          type: 'garden',
          name: 'Огород',
          x: 0.4,
          y: 0.4,
          width: plotWidthM - 0.8,
          height: gardenHeight,
        ),
      );
    }
  }

  if (hasYard) {
    var yardTop = 0.4;
    for (final zone in zones) {
      if (zone.type == 'garden') {
        yardTop = zone.y + zone.height + 0.4;
      }
    }
    var yardHeight = houseY - yardTop - 0.4;
    if (yardHeight < 2) {
      yardHeight = max(2, plotHeightM - houseY - bounds.height - 0.4);
    }
    if (yardHeight >= 2) {
      zones.add(
        PlotZone(
          type: 'yard',
          name: 'Двор',
          x: 0.4,
          y: yardTop,
          width: plotWidthM - 0.8,
          height: yardHeight,
        ),
      );
    }
  }

  return PlotLayoutResult(
    plot: PlotPlan(widthM: plotWidthM, heightM: plotHeightM, zones: zones),
  );
}

String plotZoneLabel(String type) {
  if (type == 'house') {
    return 'Дом';
  }
  if (type == 'yard') {
    return 'Двор';
  }
  if (type == 'garden') {
    return 'Огород';
  }
  if (type == 'garage') {
    return 'Гараж';
  }
  return 'Зона';
}
