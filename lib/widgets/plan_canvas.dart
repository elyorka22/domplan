import 'package:flutter/material.dart';

import '../models/floor_plan.dart';

class PlanCanvas extends StatelessWidget {
  const PlanCanvas({
    super.key,
    required this.plan,
    this.selectedRoomId,
    this.onRoomTap,
    this.padding = 24,
  });

  final FloorPlan plan;
  final String? selectedRoomId;
  final ValueChanged<String>? onRoomTap;
  final double padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onRoomTap == null
              ? null
              : (details) {
                  final roomId = _hitRoom(details.localPosition, size);
                  if (roomId != null) {
                    onRoomTap!(roomId);
                  }
                },
          child: CustomPaint(
            size: size,
            painter: PlanPainter(
              plan: plan,
              selectedRoomId: selectedRoomId,
              padding: padding,
            ),
          ),
        );
      },
    );
  }

  String? _hitRoom(Offset point, Size size) {
    final layout = PlanLayout.fromSize(plan, size, padding);
    for (final room in plan.rooms.reversed) {
      final rect = layout.roomRect(room);
      if (rect.contains(point)) {
        return room.id;
      }
    }
    return null;
  }
}

class PlanPainter extends CustomPainter {
  PlanPainter({
    required this.plan,
    required this.selectedRoomId,
    required this.padding,
  });

  final FloorPlan plan;
  final String? selectedRoomId;
  final double padding;

  @override
  void paint(Canvas canvas, Size size) {
    final layout = PlanLayout.fromSize(plan, size, padding);
    final background = Paint()..color = const Color(0xFFFFFDF8);
    canvas.drawRect(Offset.zero & size, background);

    final outline = Paint()
      ..color = const Color(0xFF202A33)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final path = Path();
    if (plan.footprint.points.isNotEmpty) {
      final first = layout.toScreen(
        plan.footprint.points.first.x,
        plan.footprint.points.first.y,
      );
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < plan.footprint.points.length; i++) {
        final point = layout.toScreen(
          plan.footprint.points[i].x,
          plan.footprint.points[i].y,
        );
        path.lineTo(point.dx, point.dy);
      }
      path.close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFF6F1E7));
      canvas.drawPath(path, outline);
    } else {
      canvas.drawRect(layout.planRect, outline);
    }

    for (final room in plan.rooms) {
      final rect = layout.roomRect(room);
      final fill = Paint()
        ..color = _roomColor(room.type, room.id == selectedRoomId);
      canvas.drawRect(rect, fill);
      canvas.drawRect(
        rect,
        Paint()
          ..color = const Color(0xFF3D3A34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = room.id == selectedRoomId ? 3 : 1.4,
      );

      String label;
      if (rect.width < 56) {
        label = room.areaM2.toStringAsFixed(1);
      } else if (rect.height >= 52 && rect.width >= 72) {
        label =
            '${room.name}\n${room.areaM2.toStringAsFixed(1)} м²\n${room.width.toStringAsFixed(1)} × ${room.height.toStringAsFixed(1)}';
      } else {
        label = '${room.name}\n${room.areaM2.toStringAsFixed(1)} м²';
      }
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Color(0xFF2C2A26),
            fontSize: 11,
            height: 1.2,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: rect.width - 8);
      text.paint(
        canvas,
        Offset(
          rect.center.dx - text.width / 2,
          rect.center.dy - text.height / 2,
        ),
      );
    }

    final windowPaint = Paint()
      ..color = const Color(0xFF3A7CA5)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.square;
    for (final window in plan.windows) {
      _drawOpening(
        canvas,
        layout,
        window.x,
        window.y,
        window.width,
        window.horizontal,
        windowPaint,
      );
    }

    final doorPaint = Paint()
      ..color = const Color(0xFF8C4A2F)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.square;
    for (final door in plan.doors) {
      _drawOpening(
        canvas,
        layout,
        door.x,
        door.y,
        door.width,
        door.horizontal,
        doorPaint,
      );
    }
  }

  void _drawOpening(
    Canvas canvas,
    PlanLayout layout,
    double x,
    double y,
    double width,
    bool horizontal,
    Paint paint,
  ) {
    if (horizontal) {
      final start = layout.toScreen(x, y);
      final end = layout.toScreen(x + width, y);
      canvas.drawLine(start, end, paint);
    } else {
      final start = layout.toScreen(x, y);
      final end = layout.toScreen(x, y + width);
      canvas.drawLine(start, end, paint);
    }
  }

  Color _roomColor(String type, bool selected) {
    Color base;
    if (type == 'living') {
      base = const Color(0xFFF8E8C4);
    } else if (type == 'kitchen') {
      base = const Color(0xFFF8E8C4);
    } else if (type == 'bedroom') {
      base = const Color(0xFFE3EBF5);
    } else if (type == 'bathroom') {
      base = const Color(0xFFD6ECE8);
    } else if (type == 'hall') {
      base = const Color(0xFFEDE6D8);
    } else if (type == 'stairs') {
      base = const Color(0xFFD8CBB8);
    } else if (type == 'office') {
      base = const Color(0xFFD9D0E3);
    } else if (type == 'dining') {
      base = const Color(0xFFE8D3C0);
    } else {
      base = const Color(0xFFE4E0D8);
    }
    if (selected) {
      return Color.lerp(base, const Color(0xFFEFCB7A), 0.45)!;
    }
    return base;
  }

  @override
  bool shouldRepaint(PlanPainter oldDelegate) {
    return oldDelegate.plan != plan ||
        oldDelegate.selectedRoomId != selectedRoomId;
  }
}

class PlanLayout {
  PlanLayout({required this.planRect, required this.scale});

  final Rect planRect;
  final double scale;

  factory PlanLayout.fromSize(FloorPlan plan, Size size, double padding) {
    final availableWidth = size.width - padding * 2;
    final availableHeight = size.height - padding * 2;
    final scaleX = availableWidth / plan.widthM;
    final scaleY = availableHeight / plan.heightM;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    final drawWidth = plan.widthM * scale;
    final drawHeight = plan.heightM * scale;
    final left = (size.width - drawWidth) / 2;
    final top = (size.height - drawHeight) / 2;
    return PlanLayout(
      planRect: Rect.fromLTWH(left, top, drawWidth, drawHeight),
      scale: scale,
    );
  }

  Offset toScreen(double x, double y) {
    return Offset(planRect.left + x * scale, planRect.top + y * scale);
  }

  Rect roomRect(PlanRoom room) {
    return Rect.fromLTWH(
      planRect.left + room.x * scale,
      planRect.top + room.y * scale,
      room.width * scale,
      room.height * scale,
    );
  }
}
