import 'dart:math';
import '../models/user_mood.dart';
import '../models/craving_entry.dart';
import '../models/daily_message.dart';
import '../models/journal_prompt.dart';

/// Helper functions demonstrating how to generate adaptive content.
/// In a real app this logic could be replaced with an AI service call.

DailyMessage generateMessage({
  required List<UserMood> moods,
  required List<CravingEntry> cravings,
}) {
  // Basic heuristics: if cravings high or mood low, use supportive tone.
  final now = DateTime.now();
  final recentMood = moods.isNotEmpty ? moods.last.intensity : 5;
  final recentCrave = cravings.isNotEmpty ? cravings.last.intensity : 0;

  String text;
  if (recentCrave >= 8) {
    text =
        "Tough moments don't define you. Take a breath and remember why you started.";
  } else if (recentMood <= 3) {
    text = "It's okay to feel down sometimes. You're still making progress.";
  } else {
    text = "Keep going – your journey is unique and you're doing great!";
  }

  return DailyMessage(id: now.toIso8601String(), text: text);
}

JournalPrompt generatePrompt({
  required List<JournalPrompt> history,
  required List<UserMood> moods,
}) {
  // Cycle through a few example prompts with some randomness.
  final possible = [
    "What made you smile today?",
    "Describe a challenge you overcame recently.",
    "How are you feeling in your body right now?",
    "What are you grateful for today?",
  ];

  final random = Random();
  final choice = possible[random.nextInt(possible.length)];

  return JournalPrompt(id: DateTime.now().toIso8601String(), prompt: choice);
}

/// Returns a suggestion text when inactivity or a high craving is detected.
String? checkForReminder({
  required List<UserMood> moods,
  required List<CravingEntry> cravings,
  Duration sinceLastActivity = const Duration(hours: 1),
}) {
  // Placeholder logic: if the latest craving intensity is high, remind.
  if (cravings.isNotEmpty && cravings.last.intensity >= 8) {
    return "Noticing a strong craving? Take a moment for a breathing exercise.";
  }
  // Could also check activity timestamps; omitted for brevity.
  return null;
}
