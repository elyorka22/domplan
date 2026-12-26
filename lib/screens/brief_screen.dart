import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../engine/footprint_math.dart';
import '../engine/geometry.dart';
import '../models/floor_plan.dart';
import '../theme/dom_theme.dart';
import '../widgets/dom_widgets.dart';
import 'rooms_screen.dart';

class BriefScreen extends StatefulWidget {
  const BriefScreen({super.key, this.houseType = 'apartment'});

  final String houseType;

  @override
  State<BriefScreen> createState() => _BriefScreenState();
}

class _BriefScreenState extends State<BriefScreen> {
  static const worldSize = 24.0;

  final List<PlanPoint> _pencilPoints = [];
  final List<PlanPoint> _contourPoints = [];
  final Map<int, double> _writtenMeters = {};
  final _metersController = TextEditingController();

  bool _closed = false;
  bool _moveSheet = false;
  int? _selectedEdge;
  String? _error;
  double _zoom = 1;
  double _panX = 0;
  double _panY = 0;
  double _zoomAtGestureStart = 1;

  @override
  void dispose() {
    _metersController.dispose();
    super.dispose();
  }

  Footprint get _footprint => Footprint(points: _contourPoints);

  void _addPencilPoint(Offset local, Size size) {
    if (_closed) {
      return;
    }
    final point = _toWorld(local, size);
    if (_pencilPoints.isNotEmpty &&
        distanceBetween(_pencilPoints.last, point) < 0.12) {
      return;
    }
    setState(() {
      _pencilPoints.add(point);
      _error = null;
    });
  }

  void _finishStroke() {
    if (_closed || _pencilPoints.length < 8) {
      return;
    }
    final start = _pencilPoints.first;
    final end = _pencilPoints.last;
    if (distanceBetween(start, end) <= 1.2) {
      _closeContour();
    }
  }

  void _closeContour() {
    if (_pencilPoints.length < 3) {
      setState(() {
        _error = 'Сначала нарисуйте контур дома карандашом.';
      });
      return;
    }
    final simplified = _simplifySketch(_pencilPoints);
    if (simplified.length < 3) {
      setState(() {
        _error = 'Контур слишком короткий. Обведите площадь дома целиком.';
      });
      return;
    }
    if (simplified.length > 1 &&
        distanceBetween(simplified.first, simplified.last) < 0.4) {
      simplified.removeLast();
    }
    if (simplified.length < 3) {
      setState(() {
        _error = 'Контур слишком короткий. Обведите площадь дома целиком.';
      });
      return;
    }
    setState(() {
      _contourPoints
        ..clear()
        ..addAll(simplified.map((point) => point.copy()));
      _closed = true;
      _selectedEdge = null;
      _writtenMeters.clear();
      _error = null;
      _zoom = 1;
      _panX = 0;
      _panY = 0;
      _moveSheet = false;
    });
  }

  List<PlanPoint> _simplifySketch(List<PlanPoint> points) {
    var minX = points.first.x;
    var maxX = points.first.x;
    var minY = points.first.y;
    var maxY = points.first.y;
    for (final point in points) {
      if (point.x < minX) {
        minX = point.x;
      }
      if (point.x > maxX) {
        maxX = point.x;
      }
      if (point.y < minY) {
        minY = point.y;
      }
      if (point.y > maxY) {
        maxY = point.y;
      }
    }
    final span = (maxX - minX) > (maxY - minY) ? (maxX - minX) : (maxY - minY);
    var epsilon = span * 0.035;
    if (epsilon < 0.18) {
      epsilon = 0.18;
    }
    var simplified = simplifyPolyline(points, epsilon);
    var guard = 0;
    while (simplified.length > 10 && guard < 6) {
      epsilon = epsilon * 1.35;
      simplified = simplifyPolyline(points, epsilon);
      guard += 1;
    }
    return simplified;
  }

  void _resetSheet() {
    setState(() {
      _pencilPoints.clear();
      _contourPoints.clear();
      _writtenMeters.clear();
      _closed = false;
      _selectedEdge = null;
      _error = null;
      _zoom = 1;
      _panX = 0;
      _panY = 0;
      _moveSheet = false;
    });
  }

  void _zoomIn() {
    setState(() {
      _zoom = _zoom * 1.25;
      if (_zoom > 4) {
        _zoom = 4;
      }
    });
  }

  void _zoomOut() {
    setState(() {
      _zoom = _zoom / 1.25;
      if (_zoom < 1) {
        _zoom = 1;
        _panX = 0;
        _panY = 0;
      }
    });
  }

  void _resetZoom() {
    setState(() {
      _zoom = 1;
      _panX = 0;
      _panY = 0;
    });
  }

  void _onSheetScaleStart(ScaleStartDetails details, Size size) {
    _zoomAtGestureStart = _zoom;
    if (!_closed && !_moveSheet && details.pointerCount == 1) {
      _addPencilPoint(details.localFocalPoint, size);
    }
  }

  void _onSheetScaleUpdate(ScaleUpdateDetails details, Size size) {
    if (details.pointerCount >= 2) {
      setState(() {
        _zoom = _zoomAtGestureStart * details.scale;
        if (_zoom < 1) {
          _zoom = 1;
        }
        if (_zoom > 4) {
          _zoom = 4;
        }
        _panX += details.focalPointDelta.dx;
        _panY += details.focalPointDelta.dy;
      });
      return;
    }
    if (_moveSheet || (_closed && _zoom > 1)) {
      setState(() {
        _panX += details.focalPointDelta.dx;
        _panY += details.focalPointDelta.dy;
      });
      return;
    }
    _addPencilPoint(details.localFocalPoint, size);
  }

  void _onSheetScaleEnd() {
    if (!_closed && !_moveSheet) {
      _finishStroke();
    }
  }

  void _onSheetScroll(PointerScrollEvent event) {
    if (event.scrollDelta.dy < 0) {
      _zoomIn();
    } else if (event.scrollDelta.dy > 0) {
      _zoomOut();
    }
  }

  Future<void> _writeMetersOnEdge(int edge) async {
    _selectedEdge = edge;
    final current =
        _writtenMeters[edge] ?? polygonEdgeLengths(_contourPoints)[edge];
    _metersController.text = current.toStringAsFixed(1);
    final value = await showDialog<double>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Размер на чертеже'),
          content: TextField(
            controller: _metersController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Длина стены, м',
              hintText: 'например 8.5',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = double.tryParse(
                  _metersController.text.replaceAll(',', '.'),
                );
                Navigator.pop(context, parsed);
              },
              child: const Text('Подписать'),
            ),
          ],
        );
      },
    );
    if (value == null || value < 0.5) {
      return;
    }

    setState(() {
      if (_writtenMeters.isEmpty) {
        scaleFootprintToEdge(_footprint, edge, value);
      } else {
        setFootprintEdgeLength(_footprint, edge, value);
      }
      _writtenMeters[edge] = value;
      _refreshWrittenMeters();
    });
  }

  void _refreshWrittenMeters() {
    final lengths = polygonEdgeLengths(_contourPoints);
    final keys = _writtenMeters.keys.toList();
    for (final key in keys) {
      if (key < lengths.length) {
        _writtenMeters[key] = lengths[key];
      }
    }
  }

  Future<void> _goToRooms() async {
    if (!_closed || _contourPoints.length < 3) {
      setState(() {
        _error = 'Нарисуйте контур и замкните его.';
      });
      return;
    }
    if (_writtenMeters.isEmpty) {
      setState(() {
        _error = 'Подпишите хотя бы одну сторону в метрах, как на чертеже.';
      });
      return;
    }

    final footprint = normalizeFootprint(_footprint);
    final area = polygonArea(footprint.points);
    if (area < 28) {
      setState(() {
        _error =
            'После метров площадь получилась меньше 28 м². Проверьте размеры.';
      });
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            RoomsScreen(houseType: widget.houseType, footprint: footprint),
      ),
    );
  }

  PlanPoint _toWorld(Offset local, Size size) {
    final view = _sheetView(size);
    var x = (local.dx - view.left) / view.scale;
    var y = (local.dy - view.top) / view.scale;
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

  SheetView _sheetView(Size size) {
    final base = _baseSheetView(size);
    final scale = base.scale * _zoom;
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final worldCenterX = (centerX - base.left) / base.scale;
    final worldCenterY = (centerY - base.top) / base.scale;
    return SheetView(
      scale: scale,
      left: centerX - worldCenterX * scale + _panX,
      top: centerY - worldCenterY * scale + _panY,
    );
  }

  SheetView _baseSheetView(Size size) {
    if (_closed && _contourPoints.length >= 3) {
      var minX = _contourPoints.first.x;
      var maxX = _contourPoints.first.x;
      var minY = _contourPoints.first.y;
      var maxY = _contourPoints.first.y;
      for (final point in _contourPoints) {
        if (point.x < minX) {
          minX = point.x;
        }
        if (point.x > maxX) {
          maxX = point.x;
        }
        if (point.y < minY) {
          minY = point.y;
        }
        if (point.y > maxY) {
          maxY = point.y;
        }
      }
      const pad = 2.4;
      minX -= pad;
      minY -= pad;
      maxX += pad;
      maxY += pad;
      final width = maxX - minX;
      final height = maxY - minY;
      final scaleX = (size.width - 24) / width;
      final scaleY = (size.height - 24) / height;
      final scale = scaleX < scaleY ? scaleX : scaleY;
      final left = (size.width - width * scale) / 2 - minX * scale;
      final top = (size.height - height * scale) / 2 - minY * scale;
      return SheetView(scale: scale, left: left, top: top);
    }

    final available = size.shortestSide - 28;
    final scale = available / worldSize;
    final left = (size.width - worldSize * scale) / 2;
    final top = (size.height - worldSize * scale) / 2;
    return SheetView(scale: scale, left: left, top: top);
  }

  int? _hitEdge(Offset local, Size size) {
    if (!_closed || _contourPoints.length < 2) {
      return null;
    }
    final view = _sheetView(size);
    final x = (local.dx - view.left) / view.scale;
    final y = (local.dy - view.top) / view.scale;
    var best = 0.7;
    int? bestIndex;
    for (var i = 0; i < _contourPoints.length; i++) {
      final distance = distanceToSegment(
        x,
        y,
        _contourPoints[i],
        _contourPoints[(i + 1) % _contourPoints.length],
      );
      if (distance < best) {
        best = distance;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  @override
  Widget build(BuildContext context) {
    final area = _closed ? polygonArea(_contourPoints) : 0.0;

    final totalSteps = widget.houseType == 'private' ? 5 : 4;
    return PaperScaffold(
      appBar: DomScreenHeader(
        title: 'Чертёж на листе',
        subtitle: 'Шаг 2 из $totalSteps',
      ),
      bottom: FilledButton(
        onPressed: _closed ? _goToRooms : _closeContour,
        child: Text(_closed ? 'Дальше: этажи и комнаты' : 'Замкнуть контур'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: StepProgress(current: 2, total: totalSteps),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              _closed
                  ? 'Проверьте размеры. Нажмите на любой, чтобы исправить. Площадь: ${area.toStringAsFixed(1)} м².'
                  : widget.houseType == 'private'
                  ? 'Нарисуйте стены дома одной линией, как на бумаге.'
                  : 'Нарисуйте стены квартиры одной линией, как на бумаге.',
              style: const TextStyle(color: DomColors.muted, fontSize: 15),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: DomColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: DomColors.border),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    return Listener(
                      onPointerSignal: (event) {
                        if (event is PointerScrollEvent) {
                          _onSheetScroll(event);
                        }
                      },
                      child: GestureDetector(
                        onScaleStart: (details) =>
                            _onSheetScaleStart(details, size),
                        onScaleUpdate: (details) =>
                            _onSheetScaleUpdate(details, size),
                        onScaleEnd: (_) => _onSheetScaleEnd(),
                        onTapUp: !_closed
                            ? null
                            : (details) {
                                final edge = _hitEdge(
                                  details.localPosition,
                                  size,
                                );
                                if (edge != null) {
                                  _writeMetersOnEdge(edge);
                                }
                              },
                        child: ClipRect(
                          child: Stack(
                            children: [
                              CustomPaint(
                                size: size,
                                painter: PaperSketchPainter(
                                  pencilPoints: _pencilPoints,
                                  contourPoints: _contourPoints,
                                  closed: _closed,
                                  selectedEdge: _selectedEdge,
                                  writtenMeters: _writtenMeters,
                                  worldSize: worldSize,
                                  view: _sheetView(size),
                                ),
                              ),
                              if (!_closed && _pencilPoints.isEmpty)
                                const Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Проведите пальцем здесь',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: DomColors.muted,
                                        ),
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'Кривые линии — это нормально',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: DomColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Рисовать',
                      onPressed: () {
                        setState(() {
                          _moveSheet = false;
                        });
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: !_moveSheet
                            ? DomColors.blue
                            : DomColors.card,
                        foregroundColor: !_moveSheet
                            ? Colors.white
                            : DomColors.ink,
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Двигать',
                      onPressed: () {
                        setState(() {
                          _moveSheet = true;
                        });
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: _moveSheet
                            ? DomColors.blue
                            : DomColors.card,
                        foregroundColor: _moveSheet
                            ? Colors.white
                            : DomColors.ink,
                        minimumSize: const Size(44, 44),
                      ),
                      icon: const Icon(Icons.open_with),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Мельче',
                      onPressed: _zoomOut,
                      icon: const Icon(Icons.remove),
                    ),
                    IconButton(
                      tooltip: 'Крупнее',
                      onPressed: _zoomIn,
                      icon: const Icon(Icons.add),
                    ),
                    TextButton(
                      onPressed: _resetZoom,
                      child: const Text('Весь лист'),
                    ),
                  ],
                ),
                Row(
                  children: [
                    TextButton(
                      onPressed: _resetSheet,
                      child: const Text(
                        'Очистить лист',
                        style: TextStyle(color: DomColors.error),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _resetSheet,
                      child: const Text('Новый лист'),
                    ),
                  ],
                ),
                if (_closed)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Подписано сторон: ${_writtenMeters.length}',
                      style: const TextStyle(color: DomColors.muted),
                    ),
                  ),
                if (_closed)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (var i = 0; i < _contourPoints.length; i++)
                          ActionChip(
                            label: Text(
                              _writtenMeters[i] == null
                                  ? 'Сторона ${i + 1}: ? м'
                                  : 'Сторона ${i + 1}: ${_writtenMeters[i]!.toStringAsFixed(1)} м',
                            ),
                            onPressed: () => _writeMetersOnEdge(i),
                          ),
                      ],
                    ),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  DomMessage(text: _error!, kind: 'error'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PaperSketchPainter extends CustomPainter {
  PaperSketchPainter({
    required this.pencilPoints,
    required this.contourPoints,
    required this.closed,
    required this.selectedEdge,
    required this.writtenMeters,
    required this.worldSize,
    required this.view,
  });

  final List<PlanPoint> pencilPoints;
  final List<PlanPoint> contourPoints;
  final bool closed;
  final int? selectedEdge;
  final Map<int, double> writtenMeters;
  final double worldSize;
  final SheetView view;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = DomColors.card);

    final scale = view.scale;
    final left = view.left;
    final top = view.top;

    Offset toScreen(PlanPoint point) {
      return Offset(left + point.x * scale, top + point.y * scale);
    }

    final paperLine = Paint()
      ..color = const Color(0x22A08B6A)
      ..strokeWidth = 1;
    if (closed) {
      const step = 28.0;
      for (var x = 0.0; x <= size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paperLine);
      }
      for (var y = 0.0; y <= size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paperLine);
      }
    } else {
      for (var i = 0; i <= worldSize; i++) {
        canvas.drawLine(
          Offset(left + i * scale, top),
          Offset(left + i * scale, top + worldSize * scale),
          paperLine,
        );
        canvas.drawLine(
          Offset(left, top + i * scale),
          Offset(left + worldSize * scale, top + i * scale),
          paperLine,
        );
      }
    }

    if (pencilPoints.length >= 2) {
      final pencil = Paint()
        ..color = closed ? const Color(0x554A433A) : const Color(0xFF4A433A)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path()
        ..moveTo(
          toScreen(pencilPoints.first).dx,
          toScreen(pencilPoints.first).dy,
        );
      for (var i = 1; i < pencilPoints.length; i++) {
        final point = toScreen(pencilPoints[i]);
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, pencil);
    }

    if (!closed || contourPoints.length < 3) {
      return;
    }

    final fill = Path()
      ..moveTo(
        toScreen(contourPoints.first).dx,
        toScreen(contourPoints.first).dy,
      );
    for (var i = 1; i < contourPoints.length; i++) {
      final point = toScreen(contourPoints[i]);
      fill.lineTo(point.dx, point.dy);
    }
    fill.close();
    canvas.drawPath(fill, Paint()..color = const Color(0x33C4A574));

    for (var i = 0; i < contourPoints.length; i++) {
      final start = toScreen(contourPoints[i]);
      final end = toScreen(contourPoints[(i + 1) % contourPoints.length]);
      final selected = selectedEdge == i;
      canvas.drawLine(
        start,
        end,
        Paint()
          ..color = selected ? const Color(0xFF8C4A2F) : const Color(0xFF3F3A34)
          ..strokeWidth = selected ? 3.2 : 1.8,
      );
      _drawDimension(canvas, start, end, writtenMeters[i], selected);
    }
  }

  void _drawDimension(
    Canvas canvas,
    Offset start,
    Offset end,
    double? meters,
    bool selected,
  ) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final length = Offset(dx, dy).distance;
    if (length < 8) {
      return;
    }
    final nx = -dy / length;
    final ny = dx / length;
    const offset = 16.0;
    final a = Offset(start.dx + nx * offset, start.dy + ny * offset);
    final b = Offset(end.dx + nx * offset, end.dy + ny * offset);
    final paint = Paint()
      ..color = selected ? const Color(0xFF8C4A2F) : const Color(0xFF6A5A45)
      ..strokeWidth = 1.2;
    canvas.drawLine(a, b, paint);
    canvas.drawLine(
      Offset(a.dx - nx * 4, a.dy - ny * 4),
      Offset(a.dx + nx * 4, a.dy + ny * 4),
      paint,
    );
    canvas.drawLine(
      Offset(b.dx - nx * 4, b.dy - ny * 4),
      Offset(b.dx + nx * 4, b.dy + ny * 4),
      paint,
    );

    final label = meters == null ? '? м' : '${meters.toStringAsFixed(1)} м';
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: meters == null
              ? const Color(0xFF8C4A2F)
              : const Color(0xFF3F3A34),
          fontSize: 12,
          fontStyle: FontStyle.italic,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    text.paint(
      canvas,
      Offset(mid.dx - text.width / 2, mid.dy - text.height / 2),
    );
  }

  @override
  bool shouldRepaint(PaperSketchPainter oldDelegate) {
    return true;
  }
}

class SheetView {
  SheetView({required this.scale, required this.left, required this.top});

  final double scale;
  final double left;
  final double top;
}
