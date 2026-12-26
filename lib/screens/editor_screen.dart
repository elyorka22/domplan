import 'package:flutter/material.dart';

import '../engine/plan_editor.dart';
import '../engine/plan_validator.dart';
import '../models/floor_plan.dart';
import '../services/project_store.dart';
import '../theme/dom_theme.dart';
import '../widgets/dom_widgets.dart';
import '../widgets/plan_canvas.dart';

class EditorScreen extends StatefulWidget {
  const EditorScreen({
    super.key,
    required this.brief,
    required this.plan,
    this.floors,
    this.projectId,
  });

  final PlanBrief brief;
  final FloorPlan plan;
  final List<FloorPlan>? floors;
  final String? projectId;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late List<FloorPlan> _floors;
  late int _floorIndex;
  String? _selectedRoomId;
  final _editor = PlanEditor();
  final _validator = PlanValidator();
  final _store = ProjectStore();
  final _viewController = TransformationController();
  final _titleController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _floors = widget.floors == null || widget.floors!.isEmpty
        ? [widget.plan]
        : widget.floors!.map((item) => item.copy()).toList();
    _floorIndex = 0;
    for (var i = 0; i < _floors.length; i++) {
      if (_floors[i].id == widget.plan.id) {
        _floorIndex = i;
        break;
      }
    }
    _titleController.text = _plan.title;
  }

  FloorPlan get _plan => _floors[_floorIndex];

  @override
  void dispose() {
    _viewController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _zoomBy(double factor) {
    final current = _viewController.value.getMaxScaleOnAxis();
    var next = current * factor;
    if (next < 0.6) {
      next = 0.6;
    }
    if (next > 4) {
      next = 4;
    }
    _viewController.value = Matrix4.identity()..scaleByDouble(next, next, 1, 1);
  }

  void _resetPlanZoom() {
    _viewController.value = Matrix4.identity();
  }

  PlanRoom? get _selectedRoom {
    if (_selectedRoomId == null) {
      return null;
    }
    for (final room in _plan.rooms) {
      if (room.id == _selectedRoomId) {
        return room;
      }
    }
    return null;
  }

  void _resize(double dw, double dh) {
    final roomId = _selectedRoomId;
    if (roomId == null) {
      return;
    }
    final changed = _editor.resizeRoom(_plan, roomId, dw, dh);
    setState(() {});
    if (!changed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Этот размер уже нельзя изменить.')),
      );
    }
  }

  Future<void> _openRooms() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: DomColors.card,
      builder: (context) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Комнаты · ${_plan.roomsAreaM2.toStringAsFixed(0)} м²',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            for (final room in _plan.rooms)
              ListTile(
                title: Text(room.name),
                trailing: Text('${room.areaM2.toStringAsFixed(1)} м²'),
                onTap: () {
                  setState(() {
                    _selectedRoomId = room.id;
                  });
                  Navigator.pop(context);
                },
              ),
          ],
        );
      },
    );
  }

  Future<void> _save() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: DomColors.card,
          title: const Text('Сохранить проект'),
          content: TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Название'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Сохранить проект'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) {
      return;
    }

    final title = _titleController.text.trim().isEmpty
        ? _plan.title
        : _titleController.text.trim();
    final project = SavedProject(
      id: widget.projectId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      updatedAt: DateTime.now(),
      brief: widget.brief,
      plan: _plan,
      floors: _floors.map((item) => item.copy()).toList(),
    );
    await _store.save(project);
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: DomColors.card,
          title: const Text('Проект сохранён'),
          content: const Text(
            'Проект сохранён. Он в списке на главном экране.',
          ),
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(this.context).popUntil((route) => route.isFirst);
              },
              child: const Text('К моим проектам'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final issues = _validator.validate(_plan, widget.brief);
    final selected = _selectedRoom;

    return PaperScaffold(
      appBar: DomScreenHeader(title: _plan.title),
      bottom: FilledButton(
        onPressed: _save,
        child: const Text('Сохранить проект'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < _floors.length; i++)
                  DomChip(
                    label: '${_floors[i].floorNumber} этаж',
                    selected: _floorIndex == i,
                    onTap: () {
                      setState(() {
                        _floorIndex = i;
                        _selectedRoomId = null;
                      });
                    },
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _openRooms,
                  icon: const Icon(Icons.menu),
                  label: const Text('Комнаты'),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Мельче',
                  onPressed: () => _zoomBy(0.8),
                  icon: const Icon(Icons.remove),
                ),
                IconButton(
                  tooltip: 'Крупнее',
                  onPressed: () => _zoomBy(1.25),
                  icon: const Icon(Icons.add),
                ),
                TextButton(
                  onPressed: _resetPlanZoom,
                  child: const Text('Весь план'),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DomCard(
                padding: const EdgeInsets.all(8),
                child: InteractiveViewer(
                  transformationController: _viewController,
                  minScale: 0.6,
                  maxScale: 4,
                  child: PlanCanvas(
                    plan: _plan,
                    selectedRoomId: _selectedRoomId,
                    onRoomTap: (roomId) {
                      setState(() {
                        _selectedRoomId = roomId;
                      });
                    },
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: DomCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    selected == null
                        ? 'Нажмите комнату на плане или откройте список.'
                        : '${selected.name}  ${selected.width.toStringAsFixed(1)} × ${selected.height.toStringAsFixed(1)} м · ${selected.areaM2.toStringAsFixed(1)} м²',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: selected == null
                            ? null
                            : () => _resize(-0.3, 0),
                        child: const Text('Уже'),
                      ),
                      OutlinedButton(
                        onPressed: selected == null
                            ? null
                            : () => _resize(0.3, 0),
                        child: const Text('Шире'),
                      ),
                      OutlinedButton(
                        onPressed: selected == null
                            ? null
                            : () => _resize(0, -0.3),
                        child: const Text('Ниже'),
                      ),
                      OutlinedButton(
                        onPressed: selected == null
                            ? null
                            : () => _resize(0, 0.3),
                        child: const Text('Выше'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DomMessage(
                    text: issues.isEmpty
                        ? 'Проверка: план проходит базовые правила.'
                        : issues.first.message,
                    kind: issues.isEmpty ? 'success' : 'warning',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
