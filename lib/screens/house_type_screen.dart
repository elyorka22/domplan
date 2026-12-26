import 'package:flutter/material.dart';

import '../theme/dom_theme.dart';
import '../widgets/dom_widgets.dart';
import 'brief_screen.dart';

class HouseTypeScreen extends StatelessWidget {
  const HouseTypeScreen({super.key});

  void _openBrief(BuildContext context, String houseType) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BriefScreen(houseType: houseType),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PaperScaffold(
      appBar: const DomScreenHeader(title: 'Тип дома'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text(
            'Что планируем? От этого зависит следующий шаг.',
            style: TextStyle(fontSize: 16, color: DomColors.muted),
          ),
          const SizedBox(height: 16),
          _TypeCard(
            title: 'Частный дом',
            subtitle: 'Дом, этажи, двор, огород и гараж на участке.',
            painter: PrivateHouseSketchPainter(),
            onTap: () => _openBrief(context, 'private'),
          ),
          const SizedBox(height: 12),
          _TypeCard(
            title: 'Квартира',
            subtitle: 'Планировка внутри контура квартиры.',
            painter: ApartmentSketchPainter(),
            onTap: () => _openBrief(context, 'apartment'),
          ),
        ],
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.title,
    required this.subtitle,
    required this.painter,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final CustomPainter painter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: DomCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 92,
              width: double.infinity,
              decoration: BoxDecoration(
                color: DomColors.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: DomColors.border),
              ),
              child: CustomPaint(painter: painter),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 15, color: DomColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class PrivateHouseSketchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = DomColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final dash = Paint()
      ..color = DomColors.muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final house = Rect.fromLTWH(
      size.width * 0.12,
      size.height * 0.22,
      size.width * 0.38,
      size.height * 0.56,
    );
    canvas.drawRect(house, stroke);
    canvas.drawLine(
      Offset(house.left, house.top + house.height * 0.45),
      Offset(house.right, house.top + house.height * 0.45),
      stroke,
    );
    canvas.drawLine(
      Offset(house.left + house.width * 0.5, house.top),
      Offset(house.left + house.width * 0.5, house.bottom),
      stroke,
    );
    final garage = Rect.fromLTWH(
      size.width * 0.56,
      size.height * 0.28,
      size.width * 0.16,
      size.height * 0.28,
    );
    canvas.drawRect(garage, stroke);
    final garden = Rect.fromLTWH(
      size.width * 0.76,
      size.height * 0.22,
      size.width * 0.14,
      size.height * 0.4,
    );
    drawDashedLine(canvas, garden.topLeft, garden.topRight, dash);
    drawDashedLine(canvas, garden.topRight, garden.bottomRight, dash);
    drawDashedLine(canvas, garden.bottomRight, garden.bottomLeft, dash);
    drawDashedLine(canvas, garden.bottomLeft, garden.topLeft, dash);
    final yard = Rect.fromLTWH(
      size.width * 0.56,
      size.height * 0.64,
      size.width * 0.34,
      size.height * 0.16,
    );
    drawDashedLine(canvas, yard.topLeft, yard.topRight, dash);
    drawDashedLine(canvas, yard.topRight, yard.bottomRight, dash);
    drawDashedLine(canvas, yard.bottomRight, yard.bottomLeft, dash);
    drawDashedLine(canvas, yard.bottomLeft, yard.topLeft, dash);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class ApartmentSketchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = DomColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    final fillBlue = Paint()..color = DomColors.bedroom;
    final fillKitchen = Paint()..color = DomColors.kitchen;
    final fillBath = Paint()..color = DomColors.bathroom;
    final outer = Rect.fromLTWH(
      size.width * 0.18,
      size.height * 0.16,
      size.width * 0.64,
      size.height * 0.68,
    );
    canvas.drawRect(outer, stroke);
    final leftTop = Rect.fromLTWH(
      outer.left,
      outer.top,
      outer.width * 0.48,
      outer.height * 0.42,
    );
    final rightTop = Rect.fromLTWH(
      leftTop.right,
      outer.top,
      outer.width * 0.52,
      outer.height * 0.42,
    );
    final hall = Rect.fromLTWH(
      outer.left,
      leftTop.bottom,
      outer.width,
      outer.height * 0.18,
    );
    final leftBottom = Rect.fromLTWH(
      outer.left,
      hall.bottom,
      outer.width * 0.55,
      outer.bottom - hall.bottom,
    );
    final rightBottom = Rect.fromLTWH(
      leftBottom.right,
      hall.bottom,
      outer.right - leftBottom.right,
      outer.bottom - hall.bottom,
    );
    canvas.drawRect(leftTop, fillBlue);
    canvas.drawRect(rightTop, fillBath);
    canvas.drawRect(leftBottom, fillKitchen);
    canvas.drawRect(rightBottom, fillBlue);
    canvas.drawRect(leftTop, stroke);
    canvas.drawRect(rightTop, stroke);
    canvas.drawRect(hall, stroke);
    canvas.drawRect(leftBottom, stroke);
    canvas.drawRect(rightBottom, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
