import 'package:firebase_ai/firebase_ai.dart';

abstract class AiService {
  Future<String> sendMessage(String text);
}

class FirebaseAiService implements AiService {
  FirebaseAiService()
    : _chat = FirebaseAI.googleAI()
          .generativeModel(
            model: 'gemini-3.6-flash',
            systemInstruction: Content.system(
              'You are a friendly travel planning assistant. '
              'Reply in the same language the user writes in.',
            ),
          )
          .startChat();

  final ChatSession _chat;

  @override
  Future<String> sendMessage(String text) async {
    final response = await _chat.sendMessage(Content.text(text));
    final reply = response.text;
    if (reply == null || reply.trim().isEmpty) {
      throw StateError('Gemini returned an empty text response.');
    }
    return reply;
  }
}
