/// A single chat message in the conversation
class ChatMessage {
  final String id;
  final String content;
  final bool isUser;      // true = user, false = assistant
  final DateTime timestamp;
  final bool isError;
  final bool isLoading;   // true = assistant is typing

  const ChatMessage({
    required this.id,
    required this.content,
    required this.isUser,
    required this.timestamp,
    this.isError   = false,
    this.isLoading = false,
  });

  /// Converts to Anthropic API message format
  Map<String, dynamic> toApiMessage() => {
    'role':    isUser ? 'user' : 'assistant',
    'content': content,
  };

  ChatMessage copyWith({
    String? content,
    bool? isLoading,
    bool? isError,
  }) => ChatMessage(
    id:        id,
    content:   content   ?? this.content,
    isUser:    isUser,
    timestamp: timestamp,
    isError:   isError   ?? this.isError,
    isLoading: isLoading ?? this.isLoading,
  );
}