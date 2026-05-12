import 'dart:convert';

import 'package:http/http.dart' as http;

enum AiAction { proofread, summarize, rewriteProfessional, rewriteConcise }

class AiService {
  AiService._();

  static const _baseUrl = 'https://openrouter.ai/api/v1/chat/completions';
  static const _model = 'openai/gpt-4o-mini';
  static const _apiKey = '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';
  static Future<String> process(String text, AiAction action) async {
    if (text.trim().isEmpty) {
      throw Exception('Please select or write some text first.');
    }
    final prompt = _buildPrompt(text, action);
    return await _call(prompt);
  }

  static Future<bool> testKey() async {
    try {
      await _call('Reply with one word: ok');
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<String> _call(String prompt) async {
    http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(_baseUrl),
            headers: {
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json',
              'HTTP-Referer': 'https://lunotebook.app',
              'X-Title': 'LUNotebook',
            },
            body: jsonEncode({
              'model': _model,
              'messages': [
                {
                  'role': 'system',
                  'content':
                      'You are a helpful writing assistant. Return only the result text — no explanations, no quotes, no preamble.'
                },
                {'role': 'user', 'content': prompt},
              ],
            }),
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw Exception(
          'Could not reach AI service. Please check your connection.');
    }

    if (response.statusCode == 200) {
      try {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final choices = body['choices'] as List<dynamic>?;
        if (choices == null || choices.isEmpty) {
          throw Exception('AI returned an empty response. Please try again.');
        }
        final content = choices.first['message']?['content'] as String?;
        if (content == null || content.trim().isEmpty) {
          throw Exception('AI returned an empty response. Please try again.');
        }
        return content.trim();
      } catch (e) {
        if (e is Exception) rethrow;
        throw Exception('Could not read AI response. Please try again.');
      }
    }

    switch (response.statusCode) {
      case 401:
        throw Exception('AI service is not configured correctly. Please contact support.');
      case 429:
        throw Exception('Too many requests. Please wait a moment and try again.');
      case 402:
        throw Exception('AI service credits are exhausted. Please contact support.');
      default:
        throw Exception('AI is not available right now. Please try again later.');
    }
  }

  static String _buildPrompt(String text, AiAction action) {
    switch (action) {
      case AiAction.proofread:
        return 'Proofread and fix all grammar, spelling, and punctuation errors in the text below. Keep the original meaning and tone:\n\n$text';
      case AiAction.summarize:
        return 'Summarize the following text in 2–3 concise sentences:\n\n$text';
      case AiAction.rewriteProfessional:
        return 'Rewrite the following text in a professional, formal tone:\n\n$text';
      case AiAction.rewriteConcise:
        return 'Rewrite the following text more concisely, removing filler while keeping all key information:\n\n$text';
    }
  }
}
