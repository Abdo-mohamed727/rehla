sealed class ChatListItem {
  const ChatListItem();
}

class ChatMessage extends ChatListItem {
  const ChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.createdAt,
  });

  final String id;
  final String text;
  final bool isUser;
  final DateTime createdAt;
}

class ChatSurface extends ChatListItem {
  const ChatSurface({required this.surfaceId});

  final String surfaceId;
}
