import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:sadhana_cart/core/config/support_config.dart';

class ChatGemini {
  // Model to use - text-bison-001 is commonly available; change if needed
  static const _model = 'text-bison-001';

  /// Calls the Generative Language REST API and returns a plain text reply or null on failure.
  static Future<String?> generateReply(String prompt) async {
    try {
      final url =
          'https://generativelanguage.googleapis.com/v1beta2/models/$_model:generate?key=$supportApiKey';

      final dio = Dio();
      final payload = {
        'prompt': {
          'text': prompt,
        },
        // Optional parameters
        'temperature': 0.2,
        'maxOutputTokens': 256,
      };

      final resp = await dio.post(url, data: jsonEncode(payload),
          options: Options(headers: {'Content-Type': 'application/json'}));

      if (resp.statusCode != null && resp.statusCode! >= 200 && resp.statusCode! < 300) {
        final data = resp.data is String ? jsonDecode(resp.data) : resp.data;

        // Try common response shapes
        if (data is Map<String, dynamic>) {
          // v1beta2 often returns 'candidates' array with 'content' or 'output'
          if (data.containsKey('candidates') && data['candidates'] is List && data['candidates'].isNotEmpty) {
            final cand = data['candidates'][0];
            if (cand is Map && cand.containsKey('content')) return cand['content']?.toString();
            if (cand is Map && cand.containsKey('output')) return cand['output']?.toString();
            if (cand is Map && cand.containsKey('text')) return cand['text']?.toString();
          }

          // fallback shapes
          if (data.containsKey('output') && data['output'] is List && data['output'].isNotEmpty) {
            final out = data['output'][0];
            if (out is Map && out.containsKey('content')) return out['content']?.toString();
            if (out is Map && out.containsKey('text')) return out['text']?.toString();
          }

          // Some responses return 'candidates' with 'content' nested under 'output'
          try {
            final cand = data['candidates']?[0];
            if (cand is Map) {
              if (cand['content'] != null) return cand['content'].toString();
              if (cand['output'] != null) return cand['output'].toString();
            }
          } catch (_) {}
        }
      }

      return null;
    } catch (e) {
      // ignore network/parsing errors and return null
      return null;
    }
  }
}

