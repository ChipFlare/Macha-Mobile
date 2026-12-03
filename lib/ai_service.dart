import 'dart:convert';
import 'package:http/http.dart' as http;
import 'store.dart';

enum AiProvider { gemini, openai, claude }

extension AiProviderX on AiProvider {
  String get label => switch (this) { AiProvider.gemini => 'Google Gemini', AiProvider.openai => 'OpenAI GPT', AiProvider.claude => 'Anthropic Claude' };
  String get shortLabel => switch (this) { AiProvider.gemini => 'Gemini', AiProvider.openai => 'GPT', AiProvider.claude => 'Claude' };
  // Model names change often - editable in Settings.
  String get defaultModel => switch (this) { AiProvider.gemini => 'gemini-2.5-flash', AiProvider.openai => 'gpt-4o-mini', AiProvider.claude => 'claude-sonnet-4-5' };
}

class AiService {
  /// msgs: [{'role': 'user'|'assistant', 'content': '...'}]
  static Future<String> chat(List<Map<String, String>> msgs, String system) async {
    final p = Store.provider;
    final key = await Store.key(p);
    if (key == null || key.isEmpty) throw 'Add your ${p.label} API key in Settings first.';
    final model = Store.model(p);
    final h = {'Content-Type': 'application/json'};
    late http.Response r;
    switch (p) {
      case AiProvider.gemini:
        r = await http.post(
          Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent'),
          headers: {...h, 'x-goog-api-key': key},
          body: jsonEncode({
            'system_instruction': {'parts': [{'text': system}]},
            'contents': [for (final m in msgs) {'role': m['role'] == 'assistant' ? 'model' : 'user', 'parts': [{'text': m['content']}]}],
          }),
        );
      case AiProvider.openai:
        r = await http.post(
          Uri.parse('https://api.openai.com/v1/chat/completions'),
          headers: {...h, 'Authorization': 'Bearer $key'},
          body: jsonEncode({'model': model, 'messages': [{'role': 'system', 'content': system}, ...msgs]}),
        );
      case AiProvider.claude:
        r = await http.post(
          Uri.parse('https://api.anthropic.com/v1/messages'),
          headers: {...h, 'x-api-key': key, 'anthropic-version': '2023-06-01'},
          body: jsonEncode({'model': model, 'max_tokens': 1024, 'system': system, 'messages': msgs}),
        );
    }
    final body = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode != 200) {
      final err = body is Map ? (body['error'] is Map ? body['error']['message'] : body['error']) : r.body;
      throw '${p.shortLabel} error ${r.statusCode}: $err';
    }
    return switch (p) {
      AiProvider.gemini => body['candidates'][0]['content']['parts'][0]['text'],
      AiProvider.openai => body['choices'][0]['message']['content'],
      AiProvider.claude => body['content'][0]['text'],
    } as String;
  }
}
