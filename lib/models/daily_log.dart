class DailyLog {
  final int mood; // 0-5
  final int cravings; // 0-5
  final List<String> triggers;
  final DateTime timestamp;

  DailyLog({
    required this.mood,
    required this.cravings,
    this.triggers = const [],
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'mood': mood,
        'cravings': cravings,
        'triggers': triggers,
        'timestamp': timestamp.toIso8601String(),
      };

  factory DailyLog.fromJson(Map<String, dynamic> json) {
    return DailyLog(
      mood: json['mood'] as int,
      cravings: json['cravings'] as int,
      triggers: List<String>.from(json['triggers'] as List<dynamic>),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
