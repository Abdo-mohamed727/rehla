import 'package:flutter/foundation.dart';
import 'package:rehla/genui/ai_service.dart';

import 'chat_message.dart';

class ChatController extends ChangeNotifier {
  ChatController({required this.aiService});

  final AiService aiService;
  final List<ChatMessage> _messages = [
    ChatMessage(
      id: 'welcome',
      text: 'Hi! I’m your travel assistant. Where would you like to go?',
      isUser: false,
      createdAt: DateTime.now(),
    ),
  ];
  var _nextMessageId = 0;
  var _isDisposed = false;
  var _isLoading = false;
  String? _errorMessage;
  String? _lastUserMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);

  Future<void> sendMessage(String text) async {
    if (_isLoading || _isDisposed) return;

    _messages.add(
      ChatMessage(
        id: 'message-${_nextMessageId++}',
        text: text,
        isUser: true,
        createdAt: DateTime.now(),
      ),
    );
    _lastUserMessage = text;
    await _requestReply(text);
  }

  Future<void> retryLastMessage() async {
    if (_isLoading || _isDisposed) return;

    final text = _lastUserMessage;
    if (text == null) return;

    await _requestReply(text);
  }

  Future<void> _requestReply(String text) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      final reply = await aiService.sendMessage(text);
      if (_isDisposed) return;

      _messages.add(
        ChatMessage(
          id: 'message-${_nextMessageId++}',
          text: reply,
          isUser: false,
          createdAt: DateTime.now(),
        ),
      );
    } catch (error) {
      if (!_isDisposed) {
        _errorMessage = 'Unable to get a reply. Please retry. $error';
      }
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
