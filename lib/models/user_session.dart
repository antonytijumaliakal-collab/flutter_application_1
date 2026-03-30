import 'daily_log.dart';

/// Represents accumulated information about the user derived from their messages.
///
/// This session model tracks past messages and any mood/craving logs that are
/// inferred from user submissions. It feeds the AI chat logic so responses can
/// adapt to the user's emotional patterns.
class UserSession {
  final List<String> pastMessages;
  final List<DailyLog> logs;
  final List<double> sentimentCompounds;

  UserSession({
    List<String>? pastMessages,
    List<DailyLog>? logs,
    List<double>? sentimentCompounds,
  }) : pastMessages = pastMessages ?? [],
       logs = logs ?? [],
       sentimentCompounds = sentimentCompounds ?? [];

  UserSession copyWith({
    List<String>? pastMessages,
    List<DailyLog>? logs,
    List<double>? sentimentCompounds,
  }) {
    return UserSession(
      pastMessages: pastMessages ?? this.pastMessages,
      logs: logs ?? this.logs,
      sentimentCompounds: sentimentCompounds ?? this.sentimentCompounds,
    );
  }

  /// Add a new user message to memory and optionally store log + sentiment.
  UserSession addMessage(String message, [DailyLog? log, double? compound]) {
    final newMessages = [...pastMessages, message];
    final newLogs = log != null ? [...logs, log] : logs;
    final newSentiments = compound != null
        ? [...sentimentCompounds, compound]
        : sentimentCompounds;
    return UserSession(
      pastMessages: newMessages,
      logs: newLogs,
      sentimentCompounds: newSentiments,
    );
  }

  double get latestSentimentCompound =>
      sentimentCompounds.isEmpty ? 0.0 : sentimentCompounds.last;

  /// Analyze patterns (very simple examples)
  bool mentionsStressAtNight() {
    // crude example: look for "night" and "stress" in past messages
    return pastMessages.any(
      (m) =>
          m.toLowerCase().contains('night') &&
          m.toLowerCase().contains('stress'),
    );
  }
}
