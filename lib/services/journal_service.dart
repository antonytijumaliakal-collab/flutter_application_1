import '../models/journal_prompt.dart';

/// Service for generating and storing journal prompts.
class JournalService {
  final List<JournalPrompt> _prompts = [];

  Future<List<JournalPrompt>> fetchPrompts() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _prompts;
  }

  Future<void> addPrompt(JournalPrompt prompt) async {
    _prompts.add(prompt);
  }
}
