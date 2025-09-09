import 'dart:convert';
import 'package:http/http.dart' as http;

// Configuration provided via environment at runtime by Dreamflow (set GEMINI_API_KEY)
const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: 'AIzaSyBxb1qJaYzkz0SBlav7H6vJXWQZ8QLTFXM');

class GeminiClient {
  GeminiClient._(this._apiKey);
  factory GeminiClient() => GeminiClient._(geminiApiKey);

  final String _apiKey;

  bool get isConfigured => _apiKey.isNotEmpty;

  /// Sends a chat-style request to Gemini and returns the assistant reply text.
  /// Supports multimodal (text + inline images) on user turns.
  /// Uses gemini-1.5-flash-latest for fast, cost-efficient answers.
  Future<String> chat({required List<GeminiMessage> messages, String model = 'gemini-1.5-flash-latest'}) async {
    if (!isConfigured) {
      throw StateError('Gemini is not configured');
    }

    final system = messages.where((m) => m.role == 'system').toList();
    final nonSystem = messages.where((m) => m.role != 'system').toList();

    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$_apiKey');

    Map<String, dynamic>? systemInstruction;
    if (system.isNotEmpty) {
      systemInstruction = {
        'role': 'system',
        'parts': [
          {'text': system.first.content},
        ],
      };
    }

    final contents = nonSystem.map((m) {
      final role = (m.role == 'assistant') ? 'model' : 'user';
      final parts = <Map<String, dynamic>>[];
      if (m.content.trim().isNotEmpty) {
        parts.add({'text': m.content});
      }
      if (m.images != null && m.images!.isNotEmpty) {
        for (final img in m.images!) {
          parts.add({
            'inlineData': {
              'mimeType': img.mimeType,
              'data': img.base64,
            }
          });
        }
      }
      return {
        'role': role,
        'parts': parts.isEmpty ? [{'text': ''}] : parts,
      };
    }).toList();

    final payload = <String, dynamic>{
      'contents': contents,
      if (systemInstruction != null) 'systemInstruction': systemInstruction,
    };

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: utf8.encode(jsonEncode(payload)),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      try {
        final err = jsonDecode(utf8.decode(response.bodyBytes));
        final msg = err is Map && err['error'] is Map ? (err['error']['message']?.toString() ?? 'Unknown error') : response.reasonPhrase ?? 'Unknown error';
        throw Exception('Gemini error ${response.statusCode}: $msg');
      } catch (_) {
        throw Exception('Gemini error ${response.statusCode}: ${response.reasonPhrase ?? 'Unknown'}');
      }
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final candidates = decoded['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final first = candidates.first as Map<String, dynamic>;
      final content = first['content'] as Map<String, dynamic>?;
      final parts = content != null ? content['parts'] as List<dynamic>? : null;
      if (parts != null && parts.isNotEmpty) {
        // Concatenate text parts if multiple
        final buffer = StringBuffer();
        for (final p in parts) {
          final text = (p as Map<String, dynamic>)['text']?.toString();
          if (text != null) buffer.write(text);
        }
        final out = buffer.toString();
        if (out.isNotEmpty) return out;
      }
    }
    throw Exception('No content returned from Gemini');
  }
}

class GeminiMessage {
  final String role; // 'user' | 'assistant' | 'system'
  final String content;
  final List<GeminiInlineImage>? images;
  GeminiMessage({required this.role, required this.content, this.images});
}

class GeminiInlineImage {
  final String mimeType; // e.g., 'image/jpeg', 'image/png'
  final String base64; // base64 without data URI prefix
  GeminiInlineImage({required this.mimeType, required this.base64});
}