import 'dart:convert';
import 'package:http/http.dart' as http;

// Configuration provided via environment at runtime by Dreamflow
const String openAIApiKey = String.fromEnvironment('OPENAI_PROXY_API_KEY');
const String openAIEndpoint = String.fromEnvironment('OPENAI_PROXY_ENDPOINT');

class OpenAIClient {
  OpenAIClient._(this._apiKey, this._endpoint);
  factory OpenAIClient() => OpenAIClient._(openAIApiKey, openAIEndpoint);

  final String _apiKey;
  final String _endpoint;

  bool get isConfigured => _apiKey.isNotEmpty && _endpoint.isNotEmpty;

  /// Sends a simple chat completion request and returns the assistant reply text.
  /// Uses gpt-4o-mini for efficient, high-quality responses.
  Future<String> chat({required List<OpenAIMessage> messages, String model = 'gpt-4o-mini'}) async {
    if (!isConfigured) {
      throw StateError('OpenAI is not configured');
    }
    final uri = Uri.parse(_endpoint.endsWith('/') ? '${_endpoint}chat/completions' : '$_endpoint/chat/completions');

    final payload = {
      'model': model,
      'messages': messages.map((m) => m.toJson()).toList(),
    };

    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        'Authorization': 'Bearer $_apiKey',
      },
      body: utf8.encode(jsonEncode(payload)),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      // Try to surface OpenAI error details
      try {
        final err = jsonDecode(utf8.decode(response.bodyBytes));
        final msg = err is Map && err['error'] is Map ? (err['error']['message']?.toString() ?? 'Unknown error') : response.reasonPhrase ?? 'Unknown error';
        throw Exception('OpenAI error ${response.statusCode}: $msg');
      } catch (_) {
        throw Exception('OpenAI error ${response.statusCode}: ${response.reasonPhrase ?? 'Unknown'}');
      }
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final choices = decoded['choices'];
    if (choices is List && choices.isNotEmpty) {
      final first = choices.first as Map<String, dynamic>;
      final message = first['message'] as Map<String, dynamic>;
      final content = message['content']?.toString();
      if (content != null && content.isNotEmpty) return content;
    }
    throw Exception('No content returned from OpenAI');
  }
}

class OpenAIMessage {
  final String role; // 'system' | 'user' | 'assistant'
  final String content;
  OpenAIMessage({required this.role, required this.content});
  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}
