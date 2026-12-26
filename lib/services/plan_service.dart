import 'package:flutter/foundation.dart';

import '../engine/brief_parser.dart';
import '../engine/geometry.dart';
import '../engine/plan_generator.dart';
import '../engine/plan_validator.dart';
import '../models/floor_plan.dart';
import 'ai_plan_client.dart';
import 'settings_store.dart';

List<FloorPlan> buildLocalPlans(PlanBrief brief) {
  return PlanGenerator().generateLocalVariants(brief);
}

class GenerateResult {
  GenerateResult({
    required this.brief,
    required this.plans,
    required this.usedAi,
    required this.message,
  });

  final PlanBrief brief;
  final List<FloorPlan> plans;
  final bool usedAi;
  final String message;
}

class PlanService {
  PlanService({
    BriefParser? parser,
    PlanGenerator? generator,
    PlanValidator? validator,
    AiPlanClient? aiClient,
    SettingsStore? settingsStore,
  }) : parser = parser ?? BriefParser(),
       generator = generator ?? PlanGenerator(),
       validator = validator ?? PlanValidator(),
       aiClient = aiClient ?? AiPlanClient(),
       settingsStore = settingsStore ?? SettingsStore();

  final BriefParser parser;
  final PlanGenerator generator;
  final PlanValidator validator;
  final AiPlanClient aiClient;
  final SettingsStore settingsStore;

  Future<GenerateResult> generate({
    required String prompt,
    required double areaM2,
    int? bedrooms,
    int? bathrooms,
    bool? hasOffice,
    bool? hasDining,
    Footprint? footprint,
    int? floors,
    String? houseType,
    PlotPlan? plot,
  }) async {
    var resolvedArea = areaM2;
    if (footprint != null && footprint.points.length >= 3) {
      resolvedArea = polygonArea(footprint.points);
    }
    final brief = parser.parse(
      prompt: prompt,
      areaM2: resolvedArea,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      hasOffice: hasOffice,
      hasDining: hasDining,
      footprint: footprint,
      floors: floors,
      houseType: houseType,
      plot: plot,
    );

    final useExternalAi = await settingsStore.loadUseExternalAi();
    if (useExternalAi) {
      final apiKey = (await settingsStore.loadApiKey()).trim();
      if (apiKey.isEmpty) {
        return _localResult(
          brief,
          'Внешний API выбран, но ключ не указан. Показаны локальные варианты.',
        );
      }

      try {
        final rawVariants = await _askExternalAi(brief, apiKey);
        final aiPlans = _validAiPlans(rawVariants, brief);
        if (aiPlans.isNotEmpty) {
          final variantCount = _countVariants(aiPlans);
          return GenerateResult(
            brief: brief,
            plans: aiPlans,
            usedAi: true,
            message:
                'ИИ предложил $variantCount вариант(а). Геометрия проверена правилами.',
          );
        }
      } catch (_) {
        // Local generator below keeps the app usable if the external API fails.
      }

      return _localResult(
        brief,
        'Внешний ИИ недоступен или вернул непроверяемый план. Показаны локальные варианты.',
      );
    }

    return _localResult(
      brief,
      'Собраны локальные варианты внутренним движком.',
    );
  }

  Future<List<Map<String, dynamic>>> _askExternalAi(
    PlanBrief brief,
    String apiKey,
  ) async {
    final apiBaseUrl = await settingsStore.loadApiBaseUrl();
    final apiModel = await settingsStore.loadApiModel();
    final backendUrl = await settingsStore.loadBackendUrl();

    if (kIsWeb) {
      try {
        return await aiClient.generateViaBackend(
          backendUrl: backendUrl,
          brief: brief,
          apiKey: apiKey,
          apiBaseUrl: apiBaseUrl,
          apiModel: apiModel,
        );
      } catch (_) {
        return aiClient.generateWithApiKey(
          apiKey: apiKey,
          apiBaseUrl: apiBaseUrl,
          apiModel: apiModel,
          brief: brief,
        );
      }
    }

    try {
      return await aiClient.generateWithApiKey(
        apiKey: apiKey,
        apiBaseUrl: apiBaseUrl,
        apiModel: apiModel,
        brief: brief,
      );
    } catch (_) {
      return aiClient.generateViaBackend(
        backendUrl: backendUrl,
        brief: brief,
        apiKey: apiKey,
        apiBaseUrl: apiBaseUrl,
        apiModel: apiModel,
      );
    }
  }

  List<FloorPlan> _validAiPlans(
    List<Map<String, dynamic>> rawVariants,
    PlanBrief brief,
  ) {
    final aiPlans = <FloorPlan>[];
    for (var i = 0; i < rawVariants.length; i++) {
      final house = _plansFromAiVariant(rawVariants[i], brief, i);
      if (house.isEmpty) {
        continue;
      }
      var houseOk = true;
      for (final plan in house) {
        final issues = validator.validate(plan, brief);
        if (validator.hasHardErrors(issues)) {
          houseOk = false;
          break;
        }
      }
      if (houseOk) {
        aiPlans.addAll(house);
      }
    }
    return aiPlans;
  }

  Future<GenerateResult> _localResult(PlanBrief brief, String message) async {
    final localPlans = await compute(buildLocalPlans, brief);
    return GenerateResult(
      brief: brief,
      plans: localPlans,
      usedAi: false,
      message: message,
    );
  }

  List<FloorPlan> _plansFromAiVariant(
    Map<String, dynamic> json,
    PlanBrief brief,
    int variantIndex,
  ) {
    final rawFloors = json['floors'] as List<dynamic>?;
    if (rawFloors != null && rawFloors.isNotEmpty) {
      if (rawFloors.length != brief.floors) {
        return [];
      }
      final plans = <FloorPlan>[];
      for (var i = 0; i < rawFloors.length; i++) {
        final floorJson = rawFloors[i] as Map<String, dynamic>;
        floorJson['floorNumber'] = floorJson['floorNumber'] ?? (i + 1);
        if (floorJson['title'] == null) {
          floorJson['title'] = json['title'];
        }
        if (floorJson['widthM'] == null) {
          floorJson['widthM'] = json['widthM'];
        }
        if (floorJson['heightM'] == null) {
          floorJson['heightM'] = json['heightM'];
        }
        final plan = generator.planFromAiJson(floorJson, brief, variantIndex);
        if (plan == null) {
          return [];
        }
        plans.add(plan);
      }
      return plans;
    }

    if (brief.floors > 1) {
      return [];
    }
    final plan = generator.planFromAiJson(json, brief, variantIndex);
    if (plan == null) {
      return [];
    }
    return [plan];
  }

  int _countVariants(List<FloorPlan> plans) {
    final seen = <int>{};
    for (final plan in plans) {
      seen.add(plan.variantIndex);
    }
    return seen.length;
  }
}
