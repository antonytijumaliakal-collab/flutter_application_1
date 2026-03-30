import 'package:flutter/material.dart';

/// Displays a simple streak indicator.
class StreakView extends StatelessWidget {
  final int days;

  const StreakView({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.local_fire_department, color: Colors.orange),
        const SizedBox(width: 4),
        Text(
          '$days‑day streak',
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ],
    );
  }
}
