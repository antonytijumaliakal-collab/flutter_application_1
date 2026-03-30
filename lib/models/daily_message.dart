// A motivational or supportive message that might be shown to the user.

class DailyMessage {
  final String id;
  final String text;
  final DateTime createdAt;

  DailyMessage({required this.id, required this.text, DateTime? createdAt})
    : createdAt = createdAt ?? DateTime.now();

  factory DailyMessage.fromJson(Map<String, dynamic> json) {
    return DailyMessage(
      id: json['id'] as String,
      text: json['text'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'text': text, 'createdAt': createdAt.toIso8601String()};
  }
}
