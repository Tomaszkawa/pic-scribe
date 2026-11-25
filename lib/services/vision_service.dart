import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class VisionException implements Exception {
  VisionException(this.message);
  final String message;

  @override
  String toString() => message;
}

class VisionService {
  VisionService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _model = 'gemini-2.0-flash';

  Uri _endpoint(String apiKey) => Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/'
        '$_model:generateContent?key=${Uri.encodeQueryComponent(apiKey.trim())}',
      );

  Future<String> describeImage({
    required Uint8List imageBytes,
    required String apiKey,
    String mimeType = 'image/jpeg',
  }) async {
    if (apiKey.trim().isEmpty) {
      throw VisionException(
        'Brak klucza API. Otwórz ustawienia i wklej klucz Gemini.',
      );
    }

    final base64Image = base64Encode(imageBytes);

    final response = await _client.post(
      _endpoint(apiKey),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'systemInstruction': {
          'parts': [
            {
              'text':
                  'Jesteś asystentem opisującym zdjęcia. Odpowiadaj po polsku, '
                  'zwięźle i konkretnie. Opisz główne obiekty, scenerię, kolory, '
                  'nastrój i istotne detale. Nie wymyślaj tego, czego nie widać.',
            },
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': 'Opisz, co jest na tym zdjęciu.'},
              {
                'inline_data': {
                  'mime_type': mimeType,
                  'data': base64Image,
                },
              },
            ],
          },
        ],
        'generationConfig': {
          'maxOutputTokens': 800,
          'temperature': 0.4,
        },
      }),
    );

    if (response.statusCode == 400 || response.statusCode == 403) {
      final detail = _extractError(response.body);
      if (detail.toLowerCase().contains('api key') ||
          detail.toLowerCase().contains('permission') ||
          response.statusCode == 403) {
        throw VisionException(
          'Nieprawidłowy klucz API. Sprawdź klucz Gemini w ustawieniach.',
        );
      }
      throw VisionException('Błąd API (${response.statusCode}): $detail');
    }
    if (response.statusCode == 429) {
      throw VisionException(
        'Limit zapytań Gemini. Spróbuj ponownie za chwilę.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw VisionException(
        'Błąd API (${response.statusCode}): ${_extractError(response.body)}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      final block = decoded['promptFeedback'];
      if (block != null) {
        throw VisionException(
          'Gemini zablokował odpowiedź (safety). Spróbuj inne zdjęcie.',
        );
      }
      throw VisionException('API nie zwróciło opisu.');
    }

    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw VisionException('Pusta odpowiedź z modelu.');
    }

    final text = parts
        .map((p) => (p as Map<String, dynamic>)['text']?.toString() ?? '')
        .where((t) => t.trim().isNotEmpty)
        .join('\n')
        .trim();

    if (text.isEmpty) {
      throw VisionException('Pusta odpowiedź z modelu.');
    }
    return text;
  }

  String _extractError(String body) {
    try {
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      return (decoded['error'] as Map<String, dynamic>?)?['message']
              ?.toString() ??
          body;
    } catch (_) {
      return body;
    }
  }
}
