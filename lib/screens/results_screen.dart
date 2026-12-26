import 'package:flutter/material.dart';

import '../engine/plan_validator.dart';
import '../models/floor_plan.dart';
import '../services/plan_service.dart';
import '../theme/dom_theme.dart';
import '../widgets/dom_widgets.dart';
import '../widgets/plan_canvas.dart';
import '../widgets/plot_canvas.dart';
import 'editor_screen.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, required this.result});

  final GenerateResult result;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  int _variantIndex = 0;
  int _floorIndex = 0;

  List<List<FloorPlan>> _groupVariants() {
    final groups = <int, List<FloorPlan>>{};
    for (final plan in widget.result.plans) {
      groups.putIfAbsent(plan.variantIndex, () => []);
      groups[plan.variantIndex]!.add(plan);
    }
    final variants = groups.values.toList();
    for (final variant in variants) {
      variant.sort((a, b) => a.floorNumber.compareTo(b.floorNumber));
    }
    return variants;
  }

  @override
  Widget build(BuildContext context) {
    final variants = _groupVariants();
    if (variants.isEmpty) {
      return const PaperScaffold(
        appBar: DomScreenHeader(title: 'Варианты'),
        body: Center(child: Text('Варианты не собрались.')),
      );
    }
    if (_variantIndex >= variants.length) {
      _variantIndex = 0;
    }
    final floors = variants[_variantIndex];
    if (_floorIndex >= floors.length) {
      _floorIndex = 0;
    }
    final plan = floors[_floorIndex];
    final issues = PlanValidator().validate(plan, widget.result.brief);
    final totalSteps = widget.result.brief.houseType == 'private' ? 5 : 4;
    final step = widget.result.brief.houseType == 'private' ? 4 : 3;

    return PaperScaffold(
      appBar: DomScreenHeader(
        title: 'Варианты',
        subtitle: 'Шаг $step из $totalSteps',
      ),
      bottom: FilledButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => EditorScreen(
                brief: widget.result.brief,
                plan: plan.copy(),
                floors: floors.map((item) => item.copy()).toList(),
              ),
            ),
          );
        },
        child: const Text('Открыть и править'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          StepProgress(current: step, total: totalSteps),
          const SizedBox(height: 16),
          if (widget.result.brief.houseType == 'private' &&
              widget.result.brief.plot != null) ...[
            DomCard(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  SizedBox(
                    height: 180,
                    child: PlotCanvas(plot: widget.result.brief.plot!),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Участок ${widget.result.brief.plot!.widthM.toStringAsFixed(0)} × ${widget.result.brief.plot!.heightM.toStringAsFixed(0)} м',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: variants.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final selected = index == _variantIndex;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _variantIndex = index;
                      _floorIndex = 0;
                    });
                  },
                  child: Container(
                    width: 108,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: DomColors.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? DomColors.blue : DomColors.border,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: PlanCanvas(
                            plan: variants[index].first,
                            padding: 4,
                          ),
                        ),
                        Text(
                          'Вариант ${index + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? DomColors.blue : DomColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${plan.roomsAreaM2.toStringAsFixed(0)} м² · ${plan.rooms.length} помещений',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: DomColors.bedroom,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  plan.source == 'ai'
                      ? 'Источник: ИИ'
                      : 'Источник: внутренний движок',
                  style: const TextStyle(fontSize: 12, color: DomColors.blue),
                ),
              ),
            ],
          ),
          if (floors.length > 1) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < floors.length; i++)
                  DomChip(
                    label: '${floors[i].floorNumber} этаж',
                    selected: _floorIndex == i,
                    onTap: () {
                      setState(() {
                        _floorIndex = i;
                      });
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          DomCard(
            padding: const EdgeInsets.all(8),
            child: SizedBox(
              height: 320,
              child: PlanCanvas(plan: plan, padding: 12),
            ),
          ),
          const SizedBox(height: 12),
          if (issues.isEmpty)
            const DomMessage(
              text: 'Проверка пройдена: комнаты подходят по площади.',
              kind: 'success',
            )
          else
            DomMessage(text: issues.first.message, kind: 'warning'),
          const SizedBox(height: 12),
          const Text(
            'Это концепт для обсуждения. Перед строительством план должен проверить специалист.',
            style: TextStyle(color: DomColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
