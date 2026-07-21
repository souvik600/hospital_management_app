import 'dart:async';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../utils/constants.dart';

class GeminiService {
  static const String _apiKey = 'Gemini API Key Here';

  static const int _maxRetries = 2;

  static const List<String> _models = [
    'gemini-flash-latest',
    'gemini-2.0-flash',
    'gemini-flash-lite-latest',
  ];

  Future<String> sendMessage(
      String userMessage,
      List<Map<String, dynamic>> history,
      ) async {
    final allHistory = history.where((m) => m['isError'] != true).toList();
    final recentHistory = allHistory.length > 6
        ? allHistory.sublist(allHistory.length - 6)
        : allHistory;

    final List<Content> chatHistory = [];
    for (final msg in recentHistory) {
      if (msg['isUser'] == true) {
        chatHistory.add(Content.text(msg['text']));
      } else {
        chatHistory.add(Content.model([TextPart(msg['text'])]));
      }
    }

    for (int modelIndex = 0; modelIndex < _models.length; modelIndex++) {
      final modelName = _models[modelIndex];
      final isLastModel = modelIndex == _models.length - 1;
      int attempt = 0;

      while (true) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: _apiKey,
            systemInstruction: Content.system(AppStrings.geminiSystemPrompt),
          );

          final chat = model.startChat(history: chatHistory);

          final response = await chat
              .sendMessage(Content.text(userMessage))
              .timeout(const Duration(seconds: 30));

          if (response.text != null && response.text!.isNotEmpty) {
            return response.text!;
          } else {
            throw Exception('EMPTY_RESPONSE');
          }
        } on TimeoutException {
          if (isLastModel) throw Exception('TIMEOUT_ERROR');
          break;
        } catch (e) {
          final err = e.toString();

          if (err.contains('503') || err.contains('UNAVAILABLE')) {
            attempt++;
            if (attempt <= _maxRetries) {
              await Future.delayed(Duration(seconds: attempt * 2));
              continue;
            }
            if (isLastModel) throw Exception('SERVER_BUSY');
            break;
          }

          if (err.contains('API_KEY') ||
              err.contains('unregistered callers') ||
              err.contains('API key not valid')) {
            throw Exception('INVALID_API_KEY');
          } else if (err.contains('429') ||
              err.contains('RESOURCE_EXHAUSTED')) {
            if (isLastModel) throw Exception('RATE_LIMIT');
            break;
          } else if (err.contains('SocketException') ||
              err.contains('Failed host lookup')) {
            throw Exception('CLIENT_ERROR');
          }

          if (isLastModel) throw Exception('GENERAL_ERROR: $e');
          break;
        }
      }
    }

    throw Exception('GENERAL_ERROR: সব মডেল fail করেছে');
  }
}