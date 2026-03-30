import 'package:flutter/material.dart';

/// A container whose color adapts based on the provided mood intensity or craving.
class AdaptiveBackground extends StatelessWidget {
  final Widget child;
  final int moodIntensity; // 1-10
  final int cravingIntensity; // 1-10

  const AdaptiveBackground({
    super.key,
    required this.child,
    this.moodIntensity = 5,
    this.cravingIntensity = 0,
  });

  Color _computeColor() {
    if (cravingIntensity >= 8) return Colors.red.shade100;
    if (moodIntensity <= 3) return Colors.blue.shade50;
    if (moodIntensity <= 6) return Colors.yellow.shade50;
    return Colors.green.shade50;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      color: _computeColor(),
      child: child,
    );
  }
}
