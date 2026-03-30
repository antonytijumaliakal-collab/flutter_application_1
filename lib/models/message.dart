enum Sender { user, ai }

class ChatMessage {
  final String text;
  final Sender sender;
  final DateTime timestamp;

  ChatMessage({required this.text, required this.sender, DateTime? timestamp})
      : timestamp = timestamp ?? DateTime.now();
}
