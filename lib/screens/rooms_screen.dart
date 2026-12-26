import 'package:flutter/material.dart';

import '../engine/geometry.dart';
import '../models/floor_plan.dart';
import '../services/plan_service.dart';
import '../widgets/dom_widgets.dart';
import 'plot_screen.dart';
import 'results_screen.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({
    super.key,
    required this.houseType,
    required this.footprint,
  });

  final String houseType;
  final Footprint footprint;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  final _roomsController = TextEditingController(
    text: '3 спальни, 2 санузла, кухня-гостиная, прихожая',
  );
  int _floors = 1;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _roomsController.dispose();
    super.dispose();
  }

  int get _totalSteps => widget.houseType == 'private' ? 5 : 4;

  Future<void> _continue() async {
    final roomsText = _roomsController.text.trim();
    if (roomsText.isEmpty) {
      setState(() {
        _error = 'Напишите, какие комнаты нужны.';
      });
      return;
    }
    final area = polygonArea(widget.footprint.points);
    if (widget.houseType == 'private') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PlotScreen(
            prompt: roomsText,
            areaM2: area,
            footprint: widget.footprint,
            floors: _floors,
          ),
        ),
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await PlanService().generate(
        prompt: roomsText,
        areaM2: area,
        footprint: widget.footprint,
        floors: _floors,
        houseType: widget.houseType,
      );
      if (!mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (context) => ResultsScreen(result: result)),
      );
    } catch (error) {
      setState(() {
        _error = 'Не получилось собрать план: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final area = polygonArea(widget.footprint.points);
    return PaperScaffold(
      appBar: DomScreenHeader(
        title: 'Этажи и комнаты',
        subtitle: 'Шаг 2 из $_totalSteps',
      ),
      bottom: FilledButton(
        onPressed: _loading ? null : _continue,
        child: Text(
          _loading
              ? 'Собираем планировку...'
              : widget.houseType == 'private'
              ? 'Далее: участок'
              : 'Начать планировку',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          StepProgress(current: 2, total: _totalSteps),
          const SizedBox(height: 16),
          DomCard(
            child: Row(
              children: [
                ContourThumb(points: widget.footprint.points),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Контур: ${area.toStringAsFixed(0)} м²',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Изменить чертёж'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Сколько этажей?',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final count in [1, 2, 3])
                DomChip(
                  label: '$count',
                  selected: _floors == count,
                  onTap: () {
                    setState(() {
                      _floors = count;
                    });
                  },
                ),
              DomChip(
                label: _floors > 3 ? '$_floors' : 'Больше',
                selected: _floors > 3,
                onTap: () {
                  setState(() {
                    if (_floors < 6) {
                      _floors = _floors < 3 ? 4 : _floors + 1;
                    }
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Что нужно: комнаты и пожелания',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _roomsController,
            minLines: 3,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: '3 спальни, 2 санузла, кухня-гостиная, прихожая',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            DomMessage(text: _error!, kind: 'error'),
          ],
        ],
      ),
    );
  }
}
