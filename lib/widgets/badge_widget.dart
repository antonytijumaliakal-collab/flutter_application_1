import 'package:flutter/material.dart';

/// Simple badge UI for milestones.
class BadgeWidget extends StatelessWidget {
  final String title;
  final IconData icon;

  const BadgeWidget({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 48, color: Colors.purple),
        const SizedBox(height: 4),
        Text(title, textAlign: TextAlign.center),
      ],
    );
  }
}
