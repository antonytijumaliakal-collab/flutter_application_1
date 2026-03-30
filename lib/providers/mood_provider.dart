import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_mood.dart';
import '../services/mood_service.dart';

/// StateNotifier managing a list of UserMood items.
class MoodNotifier extends StateNotifier<List<UserMood>> {
  final MoodService _service;

  MoodNotifier(this._service) : super([]) {
    _load();
  }

  Future<void> _load() async {
    state = await _service.fetchMoods();
  }

  Future<void> addMood(UserMood mood) async {
    await _service.addMood(mood);
    state = [...state, mood];
  }
}

/// Riverpod provider for moods.
final moodProvider = StateNotifierProvider<MoodNotifier, List<UserMood>>(
  (ref) => MoodNotifier(MoodService()),
);
