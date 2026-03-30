import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/adaptive_background.dart';
import '../utils/design_constants.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // sample state (replace with provider values later)
    final hasDrank = true; // this is intentionally constant for now
    final craving = 'Extreme';
    final mood = 'Very high';
    final note = 'Nothing';
    final fireCount = 0; // no fires logged yet

    return AdaptiveBackground(
      moodIntensity: 4,
      cravingIntensity: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Home'),
          backgroundColor: DesignConstants.primary,
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Row(
                children: [
                  const Icon(Icons.local_fire_department, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    fireCount.toString(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  DesignConstants.borderRadius,
                ),
              ),
              child: ListTile(
                leading: const Icon(Icons.warning, color: Colors.orange),
                title: const Text('Important Notice'),
                trailing: const Icon(Icons.expand_more),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Fri, Feb 20', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  DesignConstants.borderRadius,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    const Text(
                      'Alcohol Free Day',
                      style: TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '0',
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('of 0 days'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DesignConstants.primary,
                      ),
                      onPressed: () {},
                      child: const Text('Edit Log'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  DesignConstants.borderRadius,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            const Text('I Drank'),
                            const SizedBox(height: 4),
                            // because hasDrank is a const true, the false branch is dead code;
                            // update when wiring up real state
                            // ignore: dead_code
                            Text(hasDrank ? 'Yes' : 'No'),
                          ],
                        ),
                        Column(
                          children: [
                            const Text('Craving'),
                            const SizedBox(height: 4),
                            Text(craving),
                          ],
                        ),
                        Column(
                          children: [
                            const Text('Mood'),
                            const SizedBox(height: 4),
                            Text(mood),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    const Text('Note'),
                    const SizedBox(height: 4),
                    Text(note),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'DAILY MOTIVATIONS',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              color: Colors.green.shade700,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  DesignConstants.borderRadius,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Day 1',
                      style: TextStyle(fontSize: 20, color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Today might feel messy. You'll crave, you'll bargain, you'll doubt. That's ...",
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                        ),
                        onPressed: null,
                        child: const Text('View'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
