import '../models/user_mood.dart';

/// A service responsible for persisting and retrieving mood entries.
/// Currently returns mock data.
class MoodService {
  final List<UserMood> _moods = [];

  Future<List<UserMood>> fetchMoods() async {
    // In a real implementation this would read from encrypted storage or a database.
    await Future.delayed(const Duration(milliseconds: 200));
    return _moods;
  }

  Future<void> addMood(UserMood mood) async {
    _moods.add(mood);
  }
}
