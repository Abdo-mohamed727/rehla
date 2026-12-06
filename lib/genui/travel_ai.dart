import 'package:firebase_ai/firebase_ai.dart';
import 'package:genui/genui.dart' as genui;

import 'travel_catalog.dart';
import 'travel_system_prompt.dart';

const kGeminiModel = 'gemini-3.6-flash';

class TravelAi {
  TravelAi() {
    _surfaceController = genui.SurfaceController(catalogs: [travelCatalog]);
    _promptBuilder = genui.PromptBuilder.chat(
      catalog: travelCatalog,
      systemPromptFragments: [travelSystemPrompt],
    );
    _model = FirebaseAI.googleAI().generativeModel(
      model: kGeminiModel,
      systemInstruction: Content.system(_promptBuilder.systemPromptJoined()),
    );
    final chatSession = _model.startChat();

    late final genui.A2uiTransportAdapter adapter;
    adapter = genui.A2uiTransportAdapter(
      onSend: (message) async {
        await for (final chunk in chatSession.sendMessageStream(
          Content.text(message.text),
        )) {
          final text = chunk.text;
          if (text != null && text.isNotEmpty) {
            adapter.addChunk(text);
          }
        }
      },
    );
    _transportAdapter = adapter;
    _conversation = genui.Conversation(
      controller: _surfaceController,
      transport: _transportAdapter,
    );
  }

  late final genui.SurfaceController _surfaceController;
  genui.SurfaceController get surfaceController => _surfaceController;
  late final genui.PromptBuilder _promptBuilder;
  late final GenerativeModel _model;
  late final genui.A2uiTransportAdapter _transportAdapter;
  late final genui.Conversation _conversation;

  Stream<genui.ConversationEvent> get events => _conversation.events;

  Future<void> sendUserMessage(String text) {
    return _conversation.sendRequest(genui.ChatMessage.user(text));
  }

  var _disposed = false;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _conversation.dispose();
    _transportAdapter.dispose();
    _surfaceController.dispose();
  }
}
