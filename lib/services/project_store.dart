import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/floor_plan.dart';

class ProjectStore {
  static const _key = 'saved_projects';

  Future<List<SavedProject>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      return [];
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => SavedProject.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> save(SavedProject project) async {
    final projects = await loadAll();
    final index = projects.indexWhere((item) => item.id == project.id);
    if (index >= 0) {
      projects[index] = project;
    } else {
      projects.insert(0, project);
    }
    await _write(projects);
  }

  Future<void> delete(String id) async {
    final projects = await loadAll();
    projects.removeWhere((item) => item.id == id);
    await _write(projects);
  }

  Future<void> _write(List<SavedProject> projects) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(projects.map((item) => item.toJson()).toList());
    await prefs.setString(_key, encoded);
  }
}
