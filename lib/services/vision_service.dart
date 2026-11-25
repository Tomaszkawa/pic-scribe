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
  static const _endpoint = 'https://api.openai.com/v1/chat/completions';
  static const _model = 'gpt-4o';

  Future<String> describeImage({
    required Uint8List imageBytes,
    required String apiKey,
    String mimeType = 'image/jpeg',
  }) async {
    if (apiKey.trim().isEmpty) {
      throw VisionException(
        'Brak klucza API. Otwórz ustawienia i wklej klucz OpenAI.',
      );
    }

    final base64Image = base64Encode(imageBytes);
    final dataUrl = 'data:$mimeType;base64,$base64Image';

    final response = await _client.post(
      Uri.parse(_endpoint),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${apiKey.trim()}',
      },
      body: jsonEncode({
        'model': _model,
        'max_tokens': 800,
        'messages': [
          {
            'role': 'system',
            'content':
                'Jesteś asystentem opisującym zdjęcia. Odpowiadaj po polsku, '
                'zwięźle i konkretnie. Opisz główne obiekty, scenerię, kolory, '
                'nastrój i istotne detale. Nie wymyślaj tego, czego nie widać.',
          },
          {
            'role': 'user',
            'content': [
              {
                'type': 'text',
                'text': 'Opisz, co jest na tym zdjęciu.',
              },
              {
                'type': 'image_url',
                'image_url': {
                  'url': dataUrl,
                  'detail': 'auto',
                },
              },
            ],
          },
        ],
      }),
    );

    if (response.statusCode == 401) {
      throw VisionException(
        'Nieprawidłowy klucz API. Sprawdź klucz OpenAI w ustawieniach.',
      );
    }
    if (response.statusCode == 429) {
      throw VisionException(
        'Limit zapytań OpenAI. Spróbuj ponownie za chwilę.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = response.body;
      try {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        detail = (decoded['error'] as Map<String, dynamic>?)?['message']
                ?.toString() ??
            detail;
      } catch (_) {}
      throw VisionException(
        'Błąd API (${response.statusCode}): $detail',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw VisionException('API nie zwróciło opisu.');
    }
    final message = choices.first['message'] as Map<String, dynamic>?;
    final content = message?['content']?.toString().trim();
    if (content == null || content.isEmpty) {
      throw VisionException('Pusta odpowiedź z modelu.');
    }
    return content;
  }
}
