import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/craving_provider.dart';
import '../models/craving_entry.dart';
import '../utils/design_constants.dart';

/// Screen to log and view craving entries.
class CravingScreen extends ConsumerWidget {
  const CravingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(cravingProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cravings'),
        backgroundColor: DesignConstants.primary,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final c = entries[index];
          return Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DesignConstants.borderRadius),
            ),
            child: ListTile(
              leading: Icon(
                Icons.warning,
                color: c.intensity >= 7 ? Colors.red : Colors.orange,
              ),
              title: Text('Intensity ${c.intensity}'),
              subtitle: Text(c.timestamp.toLocal().toString()),
              trailing: c.resolved
                  ? const Icon(Icons.check, color: Colors.green)
                  : const SizedBox.shrink(),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: DesignConstants.accent,
        child: const Icon(Icons.add_alert),
        onPressed: () {
          final now = DateTime.now();
          ref
              .read(cravingProvider.notifier)
              .addEntry(
                CravingEntry(
                  timestamp: now,
                  intensity: (5 + now.second % 5),
                  trigger: '',
                ),
              );
        },
      ),
    );
  }
}
