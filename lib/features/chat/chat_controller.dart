import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:genui/genui.dart' as genui;
import 'package:rehla/genui/travel_ai.dart';

import 'chat_message.dart';

class ChatController extends ChangeNotifier {
  ChatController({required this.travelAi}) {
    _eventsSubscription = travelAi.events.listen(_handleConversationEvent);
  }

  final TravelAi travelAi;
  final List<ChatListItem> _messages = [
    ChatMessage(
      id: 'welcome',
      text: 'Hi! I’m your travel assistant. Where would you like to go?',
      isUser: false,
      createdAt: DateTime.now(),
    ),
  ];
  late final StreamSubscription<genui.ConversationEvent> _eventsSubscription;
  var _nextMessageId = 0;
  var _isDisposed = false;
  var _isLoading = false;
  String? _errorMessage;
  String? _lastUserMessage;
  String? _currentAiTextMessageId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<ChatListItem> get messages => List<ChatListItem>.unmodifiable(_messages);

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
    await _sendRequest(text);
  }

  Future<void> retryLastMessage() async {
    if (_isLoading || _isDisposed) return;

    final text = _lastUserMessage;
    if (text == null) return;

    _removeCurrentAiText();
    await _sendRequest(text);
  }

  Future<void> _sendRequest(String text) async {
    _currentAiTextMessageId = null;
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    try {
      await travelAi.sendUserMessage(text);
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

  void _handleConversationEvent(genui.ConversationEvent event) {
    if (_isDisposed) return;

    if (event is genui.ConversationSurfaceAdded) {
      _removeCurrentAiText();
      _messages.add(ChatSurface(surfaceId: event.surfaceId));
      notifyListeners();
    } else if (event is genui.ConversationSurfaceRemoved) {
      _messages.removeWhere(
        (item) => item is ChatSurface && item.surfaceId == event.surfaceId,
      );
      notifyListeners();
    } else if (event is genui.ConversationContentReceived) {
      _appendAiText(event.text);
    } else if (event is genui.ConversationError) {
      _errorMessage = 'Unable to get a reply. Please retry. ${event.error}';
      notifyListeners();
    }
  }

  void _appendAiText(String text) {
    if (text.isEmpty) return;

    final messageId = _currentAiTextMessageId;
    final index = messageId == null
        ? -1
        : _messages.indexWhere(
            (item) => item is ChatMessage && item.id == messageId,
          );
    if (index < 0) {
      final message = ChatMessage(
        id: 'message-${_nextMessageId++}',
        text: text,
        isUser: false,
        createdAt: DateTime.now(),
      );
      _currentAiTextMessageId = message.id;
      _messages.add(message);
    } else {
      final previous = _messages[index] as ChatMessage;
      _messages[index] = ChatMessage(
        id: previous.id,
        text: previous.text + text,
        isUser: false,
        createdAt: previous.createdAt,
      );
    }
    notifyListeners();
  }

  void _removeCurrentAiText() {
    final messageId = _currentAiTextMessageId;
    if (messageId == null) return;

    _messages.removeWhere(
      (item) => item is ChatMessage && item.id == messageId,
    );
    _currentAiTextMessageId = null;
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_eventsSubscription.cancel());
    travelAi.dispose();
    super.dispose();
  }
}
