// A journaling prompt shown to the user. May adapt based on past input.

class JournalPrompt {
  final String id;
  final String prompt;
  final DateTime generatedAt;

  JournalPrompt({required this.id, required this.prompt, DateTime? generatedAt})
    : generatedAt = generatedAt ?? DateTime.now();

  factory JournalPrompt.fromJson(Map<String, dynamic> json) {
    return JournalPrompt(
      id: json['id'] as String,
      prompt: json['prompt'] as String,
      generatedAt: DateTime.parse(json['generatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'prompt': prompt,
      'generatedAt': generatedAt.toIso8601String(),
    };
  }
}
