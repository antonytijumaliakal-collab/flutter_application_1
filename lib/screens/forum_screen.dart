import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/forum_provider.dart';
import '../screens/chatbot/chatbot_screen.dart';
import '../utils/design_constants.dart';

class ForumScreen extends ConsumerWidget {
  const ForumScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref.watch(forumProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Community Forum')),
      body: posts.isEmpty
          ? const Center(child: Text('No posts yet. Share from the chat!'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: posts.length,
              itemBuilder: (context, index) {
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.person),
                    title: Text(posts[index]),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: DesignConstants.primary,
        tooltip: 'Chat with the bot',
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const ChatbotScreen()));
        },
        child: const Icon(Icons.chat),
      ),
    );
  }
}
