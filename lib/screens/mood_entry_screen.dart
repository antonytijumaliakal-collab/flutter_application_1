import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/mood_provider.dart';
import '../models/user_mood.dart';
import '../utils/design_constants.dart';

/// Screen where user can record a mood snapshot.
class MoodEntryScreen extends ConsumerStatefulWidget {
  const MoodEntryScreen({super.key});

  @override
  ConsumerState<MoodEntryScreen> createState() => _MoodEntryScreenState();
}

class _MoodEntryScreenState extends ConsumerState<MoodEntryScreen> {
  int _intensity = 5;
  final _controller = TextEditingController();

  void _save() {
    final mood = UserMood(
      timestamp: DateTime.now(),
      intensity: _intensity,
      description: _controller.text,
    );
    ref.read(moodProvider.notifier).addMood(mood);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Mood saved')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Record Mood'),
        backgroundColor: DesignConstants.primary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('How are you feeling?', style: DesignConstants.headerStyle),
            const SizedBox(height: 16),
            Slider(
              min: 1,
              max: 10,
              divisions: 9,
              label: _intensity.toString(),
              value: _intensity.toDouble(),
              onChanged: (v) {
                setState(() => _intensity = v.toInt());
              },
            ),
            Text('Intensity: $_intensity'),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
              maxLines: 3,
            ),
            const Spacer(),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: DesignConstants.accent,
                foregroundColor: Colors.white,
              ),
              onPressed: _save,
              child: const Text('Save mood'),
            ),
          ],
        ),
      ),
    );
  }
}
