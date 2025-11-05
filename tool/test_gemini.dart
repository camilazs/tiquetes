import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

Future<void> main() async {
  final env = await _loadEnvFile();
  final apiKey = env['GEMINI_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    stderr.writeln('Falta GEMINI_API_KEY en .env');
    exitCode = 1;
    return;
  }

  const demoTitle = 'Problema para entrar al aula virtual';
  const demoDescription =
      'Intento ingresar a la plataforma pero aparece error 500 desde ayer.';

  final prompt =
      '''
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
Título: $demoTitle
Descripción: $demoDescription
''';

  final url = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey',
  );

  final requestBody = jsonEncode({
    'contents': [
      {
        'parts': [
          {'text': prompt},
        ],
      },
    ],
  });

  stdout.writeln('Llamando a Gemini...');
  final response = await http.post(
    url,
    headers: {'Content-Type': 'application/json'},
    body: requestBody,
  );

  stdout.writeln('Status: ${response.statusCode}');
  if (response.statusCode != 200) {
    stderr.writeln(response.body);
    exitCode = 1;
    return;
  }

  final body = jsonDecode(response.body) as Map<String, dynamic>;
  final candidates = body['candidates'] as List<dynamic>? ?? [];
  if (candidates.isEmpty) {
    stderr.writeln('La respuesta no contiene candidatos.');
    exitCode = 1;
    return;
  }

  final content = candidates.first['content'] as Map<String, dynamic>? ?? {};
  final parts = content['parts'] as List<dynamic>? ?? [];
  if (parts.isEmpty) {
    stderr.writeln('La respuesta no contiene partes.');
    exitCode = 1;
    return;
  }

  final text = parts.first['text'] as String? ?? '';
  stdout.writeln('Texto crudo devuelto por Gemini:\n$text');

  try {
    final parsed = jsonDecode(_extractJsonPayload(text));
    stdout.writeln('JSON parseado: ${jsonEncode(parsed)}');
  } catch (e) {
    stderr.writeln('No fue posible parsear el JSON: $e');
    exitCode = 1;
  }
}

Future<Map<String, String>> _loadEnvFile() async {
  final file = File('.env');
  if (!await file.exists()) {
    return {};
  }

  final lines = await file.readAsLines();
  final Map<String, String> env = {};
  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) {
      continue;
    }
    final index = trimmed.indexOf('=');
    if (index == -1) {
      continue;
    }
    final key = trimmed.substring(0, index).trim();
    final value = trimmed.substring(index + 1).trim();
    env[key] = value;
  }
  return env;
}

String _extractJsonPayload(String raw) {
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
