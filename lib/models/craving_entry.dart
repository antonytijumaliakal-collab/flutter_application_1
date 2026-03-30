// Represents an entry when the user records a craving event.

class CravingEntry {
  final DateTime timestamp;
  final int intensity; // 1-10
  final String trigger;
  final bool resolved;

  CravingEntry({
    required this.timestamp,
    required this.intensity,
    this.trigger = '',
    this.resolved = false,
  });

  factory CravingEntry.fromJson(Map<String, dynamic> json) {
    return CravingEntry(
      timestamp: DateTime.parse(json['timestamp'] as String),
      intensity: json['intensity'] as int,
      trigger: json['trigger'] as String? ?? '',
      resolved: json['resolved'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'intensity': intensity,
      'trigger': trigger,
      'resolved': resolved,
    };
  }
}
