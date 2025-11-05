import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class GeminiService {
  const GeminiService._();

  static Future<Map<String, dynamic>?> analyzeTicket({
    required String title,
    required String description,
  }) async {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) return null;

    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
    );

    final prompt = _buildPrompt(title: title, description: description);

    final body = {
      'contents': [
        {
          'parts': [
            {'text': prompt},
          ],
        },
      ],
    };

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    if (response.statusCode != 200) {
      return null;
    }

    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) return null;

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      if (parts == null || parts.isEmpty) return null;

      final text = parts.first['text'] as String?;
      if (text == null) return null;

      final payload = _extractJsonPayload(text);
      final result = jsonDecode(payload);

      if (result is! Map<String, dynamic>) return null;

      final fallback =
          result['respuesta_detallada'] ??
          result['respuesta'] ??
          result['respuesta_corta'];

      return {
        'categoria': (result['categoria'] as String?)?.toLowerCase(),
        'prioridad': (result['prioridad'] as String?)?.toLowerCase(),
        'respuesta_corta': result['respuesta_corta'] ?? fallback,
        'respuesta_detallada': result['respuesta_detallada'] ?? fallback,
      };
    } catch (_) {
      return null;
    }
  }

  static String _buildPrompt({
    required String title,
    required String description,
  }) {
    return '''
Eres un asistente de mesa de ayuda universitaria.

Con base en el problema del estudiante, responde SOLO en JSON con las claves:
- "categoria": una de ["plataforma", "académico", "infraestructura", "pagos", "otro"]
- "prioridad": una de ["alta", "media", "baja"]
- "respuesta_corta": máximo 2 oraciones dirigidas al estudiante con tono empático.
- "respuesta_detallada": texto que incluya 1) reconocimiento del problema, 2) explicación breve de la causa más probable, 3) una lista numerada de pasos concretos para intentar solucionarlo y 4) qué datos debe enviar si el problema continúa.

Evalúa la prioridad con estas reglas:
- Usa "alta" SOLO si el problema bloquea por completo una actividad crítica inmediata, hay riesgo para la seguridad o existe una fecha límite urgente (ej. examen hoy, pago vence hoy, laboratorio detenido).
- Usa "media" cuando afecta el funcionamiento pero existe alternativa temporal, el reporte puede esperar unas horas o no hay riesgo inmediato.
- Usa "baja" para dudas, configuraciones, solicitudes de información o incidencias menores que pueden resolverse con calma.
Si no tienes señales claras de urgencia, prefiere "media" o "baja".

La respuesta debe ser clara y práctica. No agregues texto fuera del JSON.

Problema:
Título: $title
Descripción: $description
''';
  }

  static String _extractJsonPayload(String raw) {
    var sanitized = raw.trim();
    if (sanitized.startsWith('```')) {
      sanitized = sanitized.replaceAll(RegExp(r'^```[a-zA-Z]*'), '');
      sanitized = sanitized.replaceAll('```', '');
    }
    final start = sanitized.indexOf('{');
    final end = sanitized.lastIndexOf('}');
    if (start != -1 && end != -1 && end > start) {
      sanitized = sanitized.substring(start, end + 1);
    }
    return sanitized.trim();
  }
}
