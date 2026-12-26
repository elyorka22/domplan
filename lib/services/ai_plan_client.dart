import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/floor_plan.dart';

class AiPlanClient {
  Future<List<Map<String, dynamic>>> generateWithApiKey({
    required String apiKey,
    required String apiBaseUrl,
    required String apiModel,
    required PlanBrief brief,
  }) async {
    final baseUrl = apiBaseUrl.replaceAll(RegExp(r'/$'), '');
    final uri = Uri.parse('$baseUrl/chat/completions');
    final response = await http
        .post(
          uri,
          headers: {
            'content-type': 'application/json',
            'authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': apiModel,
            'temperature': 0.4,
            'response_format': {'type': 'json_object'},
            'messages': [
              {
                'role': 'system',
                'content':
                    'You are an architectural layout assistant. Reply with a JSON object only. The plan is a concept, not a construction document.',
              },
              {'role': 'user', 'content': buildAiPrompt(brief, 3)},
            ],
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Внешний ИИ ответил кодом ${response.statusCode}');
    }

    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>? ?? [];
    if (choices.isEmpty) {
      throw Exception('Внешний ИИ вернул пустой ответ');
    }
    final first = choices.first as Map<String, dynamic>;
    final message = first['message'] as Map<String, dynamic>? ?? {};
    final content = message['content'] as String? ?? '';
    return _readVariants(content);
  }

  Future<List<Map<String, dynamic>>> generateViaBackend({
    required String backendUrl,
    required PlanBrief brief,
    String apiKey = '',
    String apiBaseUrl = '',
    String apiModel = '',
  }) async {
    final uri = Uri.parse(
      '${backendUrl.replaceAll(RegExp(r'/$'), '')}/generate',
    );
    final response = await http
        .post(
          uri,
          headers: {'content-type': 'application/json'},
          body: jsonEncode({
            'brief': brief.toJson(),
            'variants': 3,
            'apiKey': apiKey,
            'apiBaseUrl': apiBaseUrl,
            'apiModel': apiModel,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Сервер ИИ ответил кодом ${response.statusCode}');
    }

    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final variants = decoded['variants'] as List<dynamic>? ?? [];
    return variants.map((item) => item as Map<String, dynamic>).toList();
  }

  List<Map<String, dynamic>> _readVariants(String content) {
    final parsed = jsonDecode(content) as Map<String, dynamic>;
    final variants = parsed['variants'] as List<dynamic>? ?? [];
    if (variants.isEmpty) {
      throw Exception('Внешний ИИ вернул JSON без вариантов');
    }
    return variants.map((item) => item as Map<String, dynamic>).toList();
  }
}

String buildAiPrompt(PlanBrief brief, int variantCount) {
  final lines = <String>[
    'Собери концептуальные планировки дома. Если floors больше 1, верни все этажи.',
    'Верни только JSON без markdown.',
    'Формат:',
    '{',
    '  "variants": [',
    '    {',
    '      "title": "string",',
    '      "widthM": 10.0,',
    '      "heightM": 12.0,',
    '      "floors": [',
    '        {',
    '          "floorNumber": 1,',
    '          "rooms": [',
    '            {"id":"hall","name":"Прихожая","type":"hall","x":0,"y":10.5,"width":10,"height":1.5}',
    '          ]',
    '        }',
    '      ]',
    '    }',
    '  ]',
    '}',
    'Правила:',
    '- координаты в метрах, origin сверху слева, x вправо, y вниз;',
    '- комнаты прямоугольники, без наложений, строго внутри footprint.points, если контур задан;',
    '- если есть footprint, используй его вершины и длины сторон в метрах, не заменяй контур прямоугольником;',
    '- типы: hall, living, kitchen, dining, bedroom, bathroom, office, storage, stairs;',
    '- должна быть прихожая у наружной стены на первом этаже;',
    '- если этажей больше одного, на каждом этаже должна быть лестница stairs в одних и тех же координатах;',
    '- жилые комнаты касаются наружной стены;',
    '- сумма площадей комнат близка к totalAreaM2 на каждом этаже;',
    '- кухня и санузлы по возможности рядом;',
    '- спальни не должны быть проходными.',
    'Нужно вариантов: $variantCount.',
    'Бриф: ${jsonEncode(brief.toJson())}',
    'Пожелания по комнатам: ${brief.prompt}',
    'Тип жилья: ${brief.houseType}',
  ];

  if (brief.footprint != null) {
    lines.add('Контур дома в метрах: ${jsonEncode(brief.footprint!.toJson())}');
  } else {
    lines.add('Контур не нарисован, можно взять прямоугольник по площади.');
  }

  if (brief.plot != null) {
    lines.add('Участок частного дома: ${jsonEncode(brief.plot!.toJson())}');
  } else {
    lines.add('Участок не задан.');
  }

  return lines.join('\n');
}
