import 'dart:async';

import 'package:flutter/material.dart';
import 'package:genui/genui.dart' as genui;
import 'package:rehla/features/trips/services/trip_photo_service.dart';
import 'package:rehla/genui/travel_ai.dart';

import 'chat_controller.dart';
import 'chat_message.dart';

class RehlaChatApp extends StatelessWidget {
  const RehlaChatApp({super.key, required this.travelAi});

  final TravelAi travelAi;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Rehla Travel Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B5B),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: TripPhotoServiceScope(
        service: const FirebaseTripPhotoService(),
        child: ChatScreen(travelAi: travelAi),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.travelAi});

  final TravelAi travelAi;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  late final ChatController _chatController;

  @override
  void initState() {
    super.initState();
    _chatController = ChatController(travelAi: widget.travelAi);
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _chatController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty || _chatController.isLoading) return;

    unawaited(_sendAndScrollAfterReply(text));
    _textController.clear();
    _scrollToNewestMessage();
  }

  Future<void> _sendAndScrollAfterReply(String text) async {
    await _chatController.sendMessage(text);
    if (!mounted) return;
    _scrollToNewestMessage();
  }

  void _retryMessage() {
    unawaited(_retryAndScroll());
  }

  Future<void> _retryAndScroll() async {
    await _chatController.retryLastMessage();
    if (!mounted) return;
    _scrollToNewestMessage();
  }

  void _scrollToNewestMessage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: colors.primaryContainer,
              foregroundColor: colors.onPrimaryContainer,
              child: const Icon(Icons.flight_takeoff),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Travel assistant'),
                Text(
                  'Here to help you explore',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: _chatController,
              builder: (context, _) {
                final messages = _chatController.messages;
                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    return switch (message) {
                      ChatMessage() => _MessageBubble(message: message),
                      ChatSurface() => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SizedBox(
                          width: double.infinity,
                          child: genui.Surface(
                            surfaceContext: widget.travelAi.surfaceController
                                .contextFor(message.surfaceId),
                          ),
                        ),
                      ),
                    };
                  },
                );
              },
            ),
          ),
          ListenableBuilder(
            listenable: _chatController,
            builder: (context, _) {
              final errorMessage = _chatController.errorMessage;
              return SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  errorMessage,
                                  style: TextStyle(color: colors.error),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _chatController.isLoading
                                    ? null
                                    : _retryMessage,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendMessage(),
                              minLines: 1,
                              maxLines: 4,
                              decoration: InputDecoration(
                                hintText: 'Ask about your next trip...',
                                filled: true,
                                fillColor: colors.surfaceContainerLow,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(28),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton.filled(
                            onPressed: _chatController.isLoading
                                ? null
                                : _sendMessage,
                            tooltip: 'Send message',
                            icon: const Icon(Icons.send_rounded),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final backgroundColor = message.isUser
        ? colors.primary
        : colors.surfaceContainerHigh;
    final foregroundColor = message.isUser
        ? colors.onPrimary
        : colors.onSurface;

    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(message.isUser ? 20 : 6),
            bottomRight: Radius.circular(message.isUser ? 6 : 20),
          ),
        ),
        child: Text(
          message.text,
          style: TextStyle(color: foregroundColor, height: 1.35),
        ),
      ),
    );
  }
}
