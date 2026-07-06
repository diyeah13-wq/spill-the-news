enum MessageSender { user, ai }

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.sender,
    this.isError = false,
  });

  final String text;
  final MessageSender sender;
  final bool isError;
}
