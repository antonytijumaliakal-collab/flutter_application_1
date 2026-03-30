// Model representing a recorded mood snapshot by the user.
// This class can be extended with serialization and additional helpers.

class UserMood {
  final DateTime timestamp;
  final int intensity; // 1-10 scale
  final String description;

  UserMood({
    required this.timestamp,
    required this.intensity,
    this.description = '',
  });

  factory UserMood.fromJson(Map<String, dynamic> json) {
    return UserMood(
      timestamp: DateTime.parse(json['timestamp'] as String),
      intensity: json['intensity'] as int,
      description: json['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'intensity': intensity,
      'description': description,
    };
  }
}
