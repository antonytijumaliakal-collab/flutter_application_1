import 'package:flutter/material.dart';

/// Placeholder calendar view showing progress/streaks.
class ProgressCalendar extends StatelessWidget {
  const ProgressCalendar({super.key});

  @override
  Widget build(BuildContext context) {
    // For simplicity just render a grid with dummy colored boxes.
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: 30,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemBuilder: (context, index) {
        final color = index % 3 == 0 ? Colors.green : Colors.grey.shade300;
        return Container(color: color);
      },
    );
  }
}
