import 'package:flutter/material.dart';

import '../engine/plot_layout.dart';
import '../models/floor_plan.dart';
import '../services/plan_service.dart';
import '../theme/dom_theme.dart';
import '../widgets/dom_widgets.dart';
import '../widgets/plot_canvas.dart';
import 'results_screen.dart';

class PlotScreen extends StatefulWidget {
  const PlotScreen({
    super.key,
    required this.prompt,
    required this.areaM2,
    required this.footprint,
    required this.floors,
  });

  final String prompt;
  final double areaM2;
  final Footprint footprint;
  final int floors;

  @override
  State<PlotScreen> createState() => _PlotScreenState();
}

class _PlotScreenState extends State<PlotScreen> {
  final _widthController = TextEditingController(text: '20');
  final _heightController = TextEditingController(text: '30');
  final _yardController = TextEditingController(text: '150');
  final _gardenController = TextEditingController(text: '220');
  final _garageController = TextEditingController(text: '24');

  bool _hasYard = true;
  bool _hasGarden = true;
  bool _hasGarage = true;
  bool _loading = false;
  String? _error;
  PlotPlan? _plot;

  @override
  void initState() {
    super.initState();
    _rebuildPlot();
  }

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    _yardController.dispose();
    _gardenController.dispose();
    _garageController.dispose();
    super.dispose();
  }

  double _readNumber(TextEditingController controller, double fallback) {
    return double.tryParse(controller.text.replaceAll(',', '.')) ?? fallback;
  }

  void _rebuildPlot() {
    final result = buildPrivatePlot(
      houseFootprint: widget.footprint,
      plotWidthM: _readNumber(_widthController, 20),
      plotHeightM: _readNumber(_heightController, 30),
      hasYard: _hasYard,
      hasGarden: _hasGarden,
      hasGarage: _hasGarage,
      yardAreaM2: _readNumber(_yardController, 150),
      gardenAreaM2: _readNumber(_gardenController, 220),
      garageAreaM2: _readNumber(_garageController, 24),
    );
    setState(() {
      _plot = result.plot;
      _error = result.error;
    });
  }

  Future<void> _startPlanning() async {
    _rebuildPlot();
    if (_plot == null) {
      return;
    }
    setState(() {
      _loading = true;
    });
    try {
      final result = await PlanService().generate(
        prompt: widget.prompt,
        areaM2: widget.areaM2,
        footprint: widget.footprint,
        floors: widget.floors,
        houseType: 'private',
        plot: _plot,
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
    final width = _readNumber(_widthController, 20);
    final height = _readNumber(_heightController, 30);
    return PaperScaffold(
      appBar: const DomScreenHeader(title: 'Участок', subtitle: 'Шаг 3 из 5'),
      bottom: FilledButton(
        onPressed: _loading ? null : _startPlanning,
        child: Text(_loading ? 'Собираем планировку...' : 'Начать планировку'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          const StepProgress(current: 3, total: 5),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _widthController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Ширина участка',
                    suffixText: 'м',
                  ),
                  onChanged: (_) => _rebuildPlot(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _heightController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Длина участка',
                    suffixText: 'м',
                  ),
                  onChanged: (_) => _rebuildPlot(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _PlotSwitch(
            title: 'Двор',
            value: _hasYard,
            controller: _yardController,
            onChanged: (value) {
              _hasYard = value;
              _rebuildPlot();
            },
            onAreaChanged: _rebuildPlot,
          ),
          _PlotSwitch(
            title: 'Огород',
            value: _hasGarden,
            controller: _gardenController,
            onChanged: (value) {
              _hasGarden = value;
              _rebuildPlot();
            },
            onAreaChanged: _rebuildPlot,
          ),
          _PlotSwitch(
            title: 'Гараж',
            value: _hasGarage,
            controller: _garageController,
            onChanged: (value) {
              _hasGarage = value;
              _rebuildPlot();
            },
            onAreaChanged: _rebuildPlot,
          ),
          const SizedBox(height: 12),
          if (_plot != null)
            DomCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  SizedBox(height: 280, child: PlotCanvas(plot: _plot!)),
                  const SizedBox(height: 8),
                  Text(
                    'Участок ${(width * height).toStringAsFixed(0)} м²',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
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

class _PlotSwitch extends StatelessWidget {
  const _PlotSwitch({
    required this.title,
    required this.value,
    required this.controller,
    required this.onChanged,
    required this.onAreaChanged,
  });

  final String title;
  final bool value;
  final TextEditingController controller;
  final ValueChanged<bool> onChanged;
  final VoidCallback onAreaChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Switch(
            value: value,
            activeThumbColor: Colors.white,
            activeTrackColor: DomColors.blue,
            onChanged: onChanged,
          ),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          if (value)
            SizedBox(
              width: 110,
              child: TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(suffixText: 'м²'),
                onChanged: (_) => onAreaChanged(),
              ),
            ),
        ],
      ),
    );
  }
}
