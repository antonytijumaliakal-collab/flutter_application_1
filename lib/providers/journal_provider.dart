import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/journal_prompt.dart';
import '../services/journal_service.dart';

class JournalNotifier extends StateNotifier<List<JournalPrompt>> {
  final JournalService _service;

  JournalNotifier(this._service) : super([]) {
    _load();
  }

  Future<void> _load() async {
    state = await _service.fetchPrompts();
  }

  Future<void> addPrompt(JournalPrompt prompt) async {
    await _service.addPrompt(prompt);
    state = [...state, prompt];
  }
}

final journalProvider =
    StateNotifierProvider<JournalNotifier, List<JournalPrompt>>(
      (ref) => JournalNotifier(JournalService()),
    );
