import 'package:flutter/material.dart';

import '../engine/plot_layout.dart';
import '../models/floor_plan.dart';

class PlotCanvas extends StatelessWidget {
  const PlotCanvas({super.key, required this.plot});

  final PlotPlan plot;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: PlotPainter(plot: plot),
      child: const SizedBox.expand(),
    );
  }
}

class PlotPainter extends CustomPainter {
  PlotPainter({required this.plot});

  final PlotPlan plot;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFDF8),
    );

    const padding = 28.0;
    final scaleX = (size.width - padding * 2) / plot.widthM;
    final scaleY = (size.height - padding * 2) / plot.heightM;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    final left = (size.width - plot.widthM * scale) / 2;
    final top = (size.height - plot.heightM * scale) / 2;

    final plotRect = Rect.fromLTWH(
      left,
      top,
      plot.widthM * scale,
      plot.heightM * scale,
    );
    canvas.drawRect(plotRect, Paint()..color = const Color(0xFFF6F1E7));
    canvas.drawRect(
      plotRect,
      Paint()
        ..color = const Color(0xFF3F3A34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final widthLabel = TextPainter(
      text: TextSpan(
        text: '${plot.widthM.toStringAsFixed(0)} м',
        style: const TextStyle(color: Color(0xFF3F3A34), fontSize: 12),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    widthLabel.paint(
      canvas,
      Offset(plotRect.center.dx - widthLabel.width / 2, plotRect.top - 18),
    );
    final heightLabel = TextPainter(
      text: TextSpan(
        text: '${plot.heightM.toStringAsFixed(0)} м',
        style: const TextStyle(color: Color(0xFF3F3A34), fontSize: 12),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    heightLabel.paint(
      canvas,
      Offset(plotRect.left - heightLabel.width - 6, plotRect.center.dy - 8),
    );

    for (final zone in plot.zones) {
      final rect = Rect.fromLTWH(
        left + zone.x * scale,
        top + zone.y * scale,
        zone.width * scale,
        zone.height * scale,
      );
      canvas.drawRect(rect, Paint()..color = _zoneColor(zone.type));
      canvas.drawRect(
        rect,
        Paint()
          ..color = const Color(0xFF3F3A34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      final name = plotZoneLabel(zone.type);
      final area = '${zone.areaM2.toStringAsFixed(0)} м²';
      var fontSize = 11.0;
      if (rect.width < 56 || rect.height < 36) {
        fontSize = 8;
      }
      var label = '$name\n$area';
      if (rect.height < 28) {
        label = name;
      }
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: const Color(0xFF2C2A26),
            fontSize: fontSize,
            height: 1.15,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: rect.width - 4);
      text.paint(
        canvas,
        Offset(
          rect.center.dx - text.width / 2,
          rect.center.dy - text.height / 2,
        ),
      );
    }
  }

  Color _zoneColor(String type) {
    if (type == 'house') {
      return const Color(0xFFF8E8C4);
    }
    if (type == 'yard') {
      return const Color(0xFFEDE6D8);
    }
    if (type == 'garden') {
      return const Color(0xFFE3F0E2);
    }
    if (type == 'garage') {
      return const Color(0xFFE3EBF5);
    }
    return const Color(0xFFE4E0D8);
  }

  @override
  bool shouldRepaint(PlotPainter oldDelegate) {
    return true;
  }
}
