import 'package:flutter/material.dart';

import '../models/floor_plan.dart';
import '../theme/dom_theme.dart';

class PaperGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = DomColors.paper);
    final line = Paint()
      ..color = DomColors.grid
      ..strokeWidth = 1;
    const step = 24.0;
    for (var x = 0.0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (var y = 0.0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PaperScaffold extends StatelessWidget {
  const PaperScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottom,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DomColors.paper,
      appBar: appBar,
      body: CustomPaint(painter: PaperGridPainter(), child: body),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: bottom,
              ),
            ),
    );
  }
}

class DomBackButton extends StatelessWidget {
  const DomBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => Navigator.of(context).maybePop(),
      icon: const Icon(Icons.arrow_back),
      style: IconButton.styleFrom(
        backgroundColor: DomColors.card,
        side: const BorderSide(color: DomColors.border),
        minimumSize: const Size(44, 44),
      ),
    );
  }
}

class DomScreenHeader extends StatelessWidget implements PreferredSizeWidget {
  const DomScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = true,
    this.actions,
  });

  final String title;
  final String? subtitle;
  final bool showBack;
  final List<Widget>? actions;

  @override
  Size get preferredSize => Size.fromHeight(subtitle == null ? 64 : 78);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: preferredSize.height,
      titleSpacing: 12,
      title: Row(
        children: [
          if (showBack) const DomBackButton(),
          if (showBack) const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: DomColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: actions,
    );
  }
}

class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= total; i++) ...[
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= current ? DomColors.blue : DomColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          if (i != total) const SizedBox(width: 6),
        ],
      ],
    );
  }
}

class DomCard extends StatelessWidget {
  const DomCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DomColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DomColors.border),
      ),
      child: child,
    );
  }
}

class DomChip extends StatelessWidget {
  const DomChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 52),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? DomColors.blue : DomColors.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? DomColors.blue : DomColors.border,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? Colors.white : DomColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

void drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
  const dash = 6.0;
  const gap = 4.0;
  final dx = end.dx - start.dx;
  final dy = end.dy - start.dy;
  final length = Offset(dx, dy).distance;
  if (length == 0) {
    return;
  }
  var drawn = 0.0;
  while (drawn < length) {
    final startT = drawn / length;
    var endT = (drawn + dash) / length;
    if (endT > 1) {
      endT = 1;
    }
    canvas.drawLine(
      Offset(start.dx + dx * startT, start.dy + dy * startT),
      Offset(start.dx + dx * endT, start.dy + dy * endT),
      paint,
    );
    drawn += dash + gap;
  }
}

class DashedCard extends StatelessWidget {
  const DashedCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: DashedCardPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: child,
      ),
    );
  }
}

class DashedCardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(16),
    );
    canvas.drawRRect(rect, Paint()..color = DomColors.card);
    final paint = Paint()
      ..color = DomColors.border
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final path = Path()..addRRect(rect.deflate(1));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + 7;
        canvas.drawPath(
          metric.extractPath(
            distance,
            next > metric.length ? metric.length : next,
          ),
          paint,
        );
        distance += 12;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class EmptySketchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = DomColors.muted
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final left = size.width * 0.28;
    final top = size.height * 0.22;
    final right = size.width * 0.72;
    final bottom = size.height * 0.78;
    final midX = size.width * 0.52;
    final midY = size.height * 0.48;
    drawDashedLine(canvas, Offset(left, top), Offset(midX, top), paint);
    drawDashedLine(canvas, Offset(midX, top), Offset(midX, midY), paint);
    drawDashedLine(canvas, Offset(midX, midY), Offset(right, midY), paint);
    drawDashedLine(canvas, Offset(right, midY), Offset(right, bottom), paint);
    drawDashedLine(canvas, Offset(right, bottom), Offset(left, bottom), paint);
    drawDashedLine(canvas, Offset(left, bottom), Offset(left, top), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ContourThumb extends StatelessWidget {
  const ContourThumb({super.key, required this.points, this.size = 52});

  final List<PlanPoint> points;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: ContourThumbPainter(points: points)),
    );
  }
}

class ContourThumbPainter extends CustomPainter {
  ContourThumbPainter({required this.points});

  final List<PlanPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 3) {
      return;
    }
    var minX = points.first.x;
    var maxX = points.first.x;
    var minY = points.first.y;
    var maxY = points.first.y;
    for (final point in points) {
      if (point.x < minX) minX = point.x;
      if (point.x > maxX) maxX = point.x;
      if (point.y < minY) minY = point.y;
      if (point.y > maxY) maxY = point.y;
    }
    final width = maxX - minX;
    final height = maxY - minY;
    if (width <= 0 || height <= 0) {
      return;
    }
    const pad = 6.0;
    final scaleX = (size.width - pad * 2) / width;
    final scaleY = (size.height - pad * 2) / height;
    final scale = scaleX < scaleY ? scaleX : scaleY;
    final left = (size.width - width * scale) / 2;
    final top = (size.height - height * scale) / 2;
    final path = Path()
      ..moveTo(
        left + (points.first.x - minX) * scale,
        top + (points.first.y - minY) * scale,
      );
    for (var i = 1; i < points.length; i++) {
      path.lineTo(
        left + (points[i].x - minX) * scale,
        top + (points[i].y - minY) * scale,
      );
    }
    path.close();
    canvas.drawPath(path, Paint()..color = DomColors.paper);
    canvas.drawPath(
      path,
      Paint()
        ..color = DomColors.blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(ContourThumbPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class DomMessage extends StatelessWidget {
  const DomMessage({super.key, required this.text, this.kind = 'warning'});

  final String text;
  final String kind;

  @override
  Widget build(BuildContext context) {
    Color bg = DomColors.warningBg;
    Color fg = DomColors.warning;
    IconData icon = Icons.warning_amber_rounded;
    if (kind == 'error') {
      bg = DomColors.errorBg;
      fg = DomColors.error;
      icon = Icons.error_outline;
    } else if (kind == 'success') {
      bg = DomColors.successBg;
      fg = DomColors.success;
      icon = Icons.check_circle_outline;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: fg, height: 1.3)),
          ),
        ],
      ),
    );
  }
}
