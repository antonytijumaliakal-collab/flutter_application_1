import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';
import '../utils/design_constants.dart';
import '../widgets/badge_widget.dart';
import '../widgets/progress_calendar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: DesignConstants.primary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: DesignConstants.accent,
              child: const Icon(Icons.person, size: 48, color: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 80,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: const [
                BadgeWidget(title: '1‑day streak', icon: Icons.star),
                SizedBox(width: 12),
                BadgeWidget(title: '5 Journals', icon: Icons.book),
                SizedBox(width: 12),
                BadgeWidget(title: 'First Share', icon: Icons.share),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DesignConstants.borderRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Goals',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('• Build healthy habits\n• Reflect daily'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DesignConstants.borderRadius),
            ),
            margin: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: const [
                Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                    'Progress Calendar',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(height: 200, child: ProgressCalendar()),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DesignConstants.borderRadius),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('Allow notifications'),
                  secondary: const Icon(Icons.notifications),
                  value: settings.allowNotifications,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .toggleNotifications(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('Enable reminders'),
                  subtitle: const Text('Opt-in for context sensitive nudges'),
                  secondary: const Icon(Icons.alarm),
                  value: settings.remindersEnabled,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).toggleReminders(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: const Text('Share anonymous mood data'),
                  secondary: const Icon(Icons.shield),
                  value: settings.shareMoodData,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).toggleSharing(v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
