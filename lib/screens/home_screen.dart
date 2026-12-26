import 'package:flutter/material.dart';

import '../models/floor_plan.dart';
import '../services/project_store.dart';
import '../theme/dom_theme.dart';
import '../widgets/dom_widgets.dart';
import '../widgets/plan_canvas.dart';
import 'editor_screen.dart';
import 'house_type_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _store = ProjectStore();
  List<SavedProject> _projects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final projects = await _store.loadAll();
    setState(() {
      _projects = projects;
      _loading = false;
    });
  }

  Future<void> _openBrief() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const HouseTypeScreen()));
    await _reload();
  }

  Future<void> _openProject(SavedProject project) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => EditorScreen(
          brief: project.brief,
          plan: project.plan.copy(),
          floors: project.floors.map((item) => item.copy()).toList(),
          projectId: project.id,
        ),
      ),
    );
    await _reload();
  }

  Future<void> _confirmDelete(SavedProject project) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: DomColors.card,
          title: Text('Удалить «${project.title}»?'),
          content: Text(
            'План на ${project.brief.totalAreaM2.toStringAsFixed(0)} м² удалится с этого устройства. Вернуть его не получится.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Оставить'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Удалить проект'),
            ),
          ],
        );
      },
    );
    if (shouldDelete == true) {
      await _store.delete(project.id);
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 900;
    return PaperScaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 16, 8),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'ДомПлан',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              color: DomColors.ink,
                            ),
                          ),
                        ),
                        if (wide)
                          TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const SettingsScreen(),
                                ),
                              );
                            },
                            child: const Text('Настройки'),
                          )
                        else
                          IconButton(
                            tooltip: 'Настройки',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const SettingsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.tune),
                            style: IconButton.styleFrom(
                              backgroundColor: DomColors.card,
                              side: const BorderSide(color: DomColors.border),
                              minimumSize: const Size(44, 44),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      children: [
                        const Text(
                          'Сначала выберите: частный дом или квартира. Для дома можно задать участок, двор, огород и гараж.',
                          style: TextStyle(
                            fontSize: 16,
                            color: DomColors.muted,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (wide) ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 260,
                              height: 56,
                              child: FilledButton.icon(
                                onPressed: _openBrief,
                                icon: const Icon(Icons.add),
                                label: const Text('Новая планировка'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                        const Text(
                          'Мои проекты',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_projects.isEmpty)
                          DashedCard(
                            child: Column(
                              children: [
                                SizedBox(
                                  height: 88,
                                  width: 140,
                                  child: CustomPaint(
                                    painter: EmptySketchPainter(),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Пока нет сохранённых проектов',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Нарисуйте контур пальцем — получите черновой план комнат.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: DomColors.muted),
                                ),
                              ],
                            ),
                          )
                        else if (wide)
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final project in _projects)
                                SizedBox(
                                  width: 320,
                                  child: _ProjectCard(
                                    project: project,
                                    onOpen: () => _openProject(project),
                                    onDelete: () => _confirmDelete(project),
                                  ),
                                ),
                            ],
                          )
                        else
                          ..._projects.map((project) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _ProjectCard(
                                project: project,
                                onOpen: () => _openProject(project),
                                onDelete: () => _confirmDelete(project),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                  if (!wide)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: SizedBox(
                        height: 60,
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _openBrief,
                          icon: const Icon(Icons.add),
                          label: const Text('Новая планировка'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.onOpen,
    required this.onDelete,
  });

  final SavedProject project;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return DomCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: PlanCanvas(plan: project.plan, padding: 4),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: onOpen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${project.brief.totalAreaM2.toStringAsFixed(0)} м² · ${project.floors.length} этаж · ${project.plan.rooms.length} помещений',
                    style: const TextStyle(
                      fontSize: 13,
                      color: DomColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Открыть',
                    style: TextStyle(
                      color: DomColors.blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Удалить проект «${project.title}»',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, color: DomColors.error),
          ),
        ],
      ),
    );
  }
}
