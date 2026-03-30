import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Simple list-of-strings provider for forum posts.
class ForumNotifier extends StateNotifier<List<String>> {
  ForumNotifier() : super([]);

  void addPost(String content) {
    if (content.trim().isEmpty) return;
    state = [...state, content];
  }
}

final forumProvider = StateNotifierProvider<ForumNotifier, List<String>>(
  (ref) => ForumNotifier(),
);