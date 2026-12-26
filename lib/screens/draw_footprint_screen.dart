import 'package:flutter/material.dart';

import '../engine/footprint_math.dart';
import '../engine/geometry.dart';
import '../models/floor_plan.dart';

class DrawFootprintScreen extends StatefulWidget {
  const DrawFootprintScreen({super.key, this.initial});

  final Footprint? initial;

  @override
  State<DrawFootprintScreen> createState() => _DrawFootprintScreenState();
}

class _DrawFootprintScreenState extends State<DrawFootprintScreen> {
  static const worldSize = 24.0;

  final List<PlanPoint> _points = [];
  bool _closed = false;
  bool _freehand = false;
  int? _selectedEdge;
  final _lengthController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      for (final point in widget.initial!.points) {
        _points.add(point.copy());
      }
      _closed = _points.length >= 3;
    }
  }

  @override
  void dispose() {
    _lengthController.dispose();
    super.dispose();
  }

  Footprint get _footprint => Footprint(points: _points);

  void _addPoint(Offset local, Size size) {
    if (_closed) {
      return;
    }
    final point = _toWorld(local, size);
    if (_points.isNotEmpty) {
      final last = _points.last;
      if (distanceBetween(last, point) < 0.25) {
        return;
      }
    }
    setState(() {
      _points.add(point);
    });
  }

  void _closeContour() {
    if (_points.length < 3) {
      return;
    }
    if (_freehand) {
      final simplified = simplifyPolyline(_points, 0.25);
      _points
        ..clear()
        ..addAll(simplified);
    }
    setState(() {
      _closed = true;
    });
  }

  void _reset() {
    setState(() {
      _points.clear();
      _closed = false;
      _selectedEdge = null;
    });
  }

  void _usePreset(Footprint footprint) {
    setState(() {
      _points
        ..clear()
        ..addAll(footprint.points.map((point) => point.copy()));
      _closed = true;
      _selectedEdge = null;
    });
  }

  Future<void> _editSelectedEdge() async {
    final edge = _selectedEdge;
    if (edge == null) {
      return;
    }
    _lengthController.text = polygonEdgeLengths(
      _points,
    )[edge].toStringAsFixed(2);
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Сторона ${edge + 1}, метры'),
          content: TextField(
            controller: _lengthController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Длина стены, м',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'scale'),
              child: const Text('Масштаб всего контура'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, 'edge'),
              child: const Text('Только эта стена'),
            ),
          ],
        );
      },
    );
    final length = double.tryParse(_lengthController.text.replaceAll(',', '.'));
    if (length == null || result == null) {
      return;
    }
    setState(() {
      if (result == 'scale') {
        scaleFootprintToEdge(_footprint, edge, length);
      } else {
        setFootprintEdgeLength(_footprint, edge, length);
      }
    });
  }

  PlanPoint _toWorld(Offset local, Size size) {
    final scale = _scale(size);
    final left = (size.width - worldSize * scale) / 2;
    final top = (size.height - worldSize * scale) / 2;
    var x = (local.dx - left) / scale;
    var y = (local.dy - top) / scale;
    if (x < 0) {
      x = 0;
    }
    if (x > worldSize) {
      x = worldSize;
    }
    if (y < 0) {
      y = 0;
    }
    if (y > worldSize) {
      y = worldSize;
    }
    return PlanPoint(x: x, y: y);
  }

  double _scale(Size size) {
    final available = size.shortestSide - 24;
    return available / worldSize;
  }

  @override
  Widget build(BuildContext context) {
    final area = _closed ? polygonArea(_points) : 0.0;
    final lengths = _closed ? polygonEdgeLengths(_points) : <double>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Контур дома')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              _closed
                  ? 'Контур замкнут. Нажмите сторону и задайте её длину в метрах. Площадь: ${area.toStringAsFixed(1)} м².'
                  : 'Нарисуйте контур дома. Можно ставить углы или вести свободную линию, в том числе с изломами.',
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                return GestureDetector(
                  onTapDown: _freehand
                      ? null
                      : (details) => _addPoint(details.localPosition, size),
                  onPanStart: _freehand
                      ? (details) => _addPoint(details.localPosition, size)
                      : null,
                  onPanUpdate: _freehand
                      ? (details) => _addPoint(details.localPosition, size)
                      : null,
                  onTapUp: !_closed
                      ? null
                      : (details) {
                          final edge = _hitEdge(details.localPosition, size);
                          setState(() {
                            _selectedEdge = edge;
                          });
                          if (edge != null) {
                            _editSelectedEdge();
                          }
                        },
                  child: CustomPaint(
                    size: size,
                    painter: _FootprintPainter(
                      points: _points,
                      closed: _closed,
                      selectedEdge: _selectedEdge,
                      worldSize: worldSize,
                    ),
                  ),
                );
              },
            ),
          ),
          if (_closed)
            SizedBox(
              height: 72,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: lengths.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(
                        'Сторона ${index + 1}: ${lengths[index].toStringAsFixed(2)} м',
                      ),
                      onPressed: () {
                        setState(() {
                          _selectedEdge = index;
                        });
                        _editSelectedEdge();
                      },
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('Свободная линия'),
                  selected: _freehand,
                  onSelected: _closed
                      ? null
                      : (value) => setState(() => _freehand = value),
                ),
                OutlinedButton(
                  onPressed: () => _usePreset(Footprint.rectangle(12, 10)),
                  child: const Text('Прямоугольник 12×10'),
                ),
                OutlinedButton(
                  onPressed: () => _usePreset(lShapeFootprint()),
                  child: const Text('Г-образный'),
                ),
                OutlinedButton(onPressed: _reset, child: const Text('Сброс')),
                OutlinedButton(
                  onPressed: _closed ? null : _closeContour,
                  child: const Text('Замкнуть'),
                ),
                FilledButton(
                  onPressed: !_closed || area < 28
                      ? null
                      : () {
                          Navigator.pop(
                            context,
                            normalizeFootprint(_footprint),
                          );
                        },
                  child: const Text('Использовать контур'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int? _hitEdge(Offset local, Size size) {
    if (_points.length < 2) {
      return null;
    }
    final scale = _scale(size);
    final left = (size.width - worldSize * scale) / 2;
    final top = (size.height - worldSize * scale) / 2;
    final x = (local.dx - left) / scale;
    final y = (local.dy - top) / scale;
    var best = 0.45;
    int? bestIndex;
    for (var i = 0; i < _points.length; i++) {
      final distance = distanceToSegment(
        x,
        y,
        _points[i],
        _points[(i + 1) % _points.length],
      );
      if (distance < best) {
        best = distance;
        bestIndex = i;
      }
    }
    return bestIndex;
  }
}

class _FootprintPainter extends CustomPainter {
  _FootprintPainter({
    required this.points,
    required this.closed,
    required this.selectedEdge,
    required this.worldSize,
  });

  final List<PlanPoint> points;
  final bool closed;
  final int? selectedEdge;
  final double worldSize;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF4F0E6),
    );
    final scale = (size.shortestSide - 24) / worldSize;
    final left = (size.width - worldSize * scale) / 2;
    final top = (size.height - worldSize * scale) / 2;

    Offset toScreen(PlanPoint point) {
      return Offset(left + point.x * scale, top + point.y * scale);
    }

    final grid = Paint()
      ..color = const Color(0xFFD9D0C1)
      ..strokeWidth = 1;
    for (var i = 0; i <= worldSize; i++) {
      canvas.drawLine(
        Offset(left + i * scale, top),
        Offset(left + i * scale, top + worldSize * scale),
        grid,
      );
      canvas.drawLine(
        Offset(left, top + i * scale),
        Offset(left + worldSize * scale, top + i * scale),
        grid,
      );
    }

    if (points.isEmpty) {
      return;
    }

    final path = Path()
      ..moveTo(toScreen(points.first).dx, toScreen(points.first).dy);
    for (var i = 1; i < points.length; i++) {
      final point = toScreen(points[i]);
      path.lineTo(point.dx, point.dy);
    }
    if (closed) {
      path.close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFE7D7B8));
    }

    for (var i = 0; i < points.length - (closed ? 0 : 1); i++) {
      final start = toScreen(points[i]);
      final end = toScreen(points[(i + 1) % points.length]);
      canvas.drawLine(
        start,
        end,
        Paint()
          ..color = selectedEdge == i
              ? const Color(0xFF8C4A2F)
              : const Color(0xFF2C2A26)
          ..strokeWidth = selectedEdge == i ? 4 : 2.4,
      );
      if (closed) {
        final length = distanceBetween(
          points[i],
          points[(i + 1) % points.length],
        );
        final mid = Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2);
        final text = TextPainter(
          text: TextSpan(
            text: '${length.toStringAsFixed(1)} м',
            style: const TextStyle(color: Color(0xFF2C2A26), fontSize: 11),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        text.paint(canvas, mid);
      }
    }

    for (final point in points) {
      canvas.drawCircle(
        toScreen(point),
        4,
        Paint()..color = const Color(0xFF8C4A2F),
      );
    }
  }

  @override
  bool shouldRepaint(_FootprintPainter oldDelegate) {
    return true;
  }
}
