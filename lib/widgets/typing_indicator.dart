import 'package:flutter/material.dart';

/// Simple typing indicator widget with animated dots.
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _dotAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _dotAnimation = Tween<double>(begin: 0.0, end: 8.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _dotAnimation,
          builder: (context, child) => Padding(
            padding: EdgeInsets.symmetric(horizontal: _dotAnimation.value / 2),
            child: const Text('•', style: TextStyle(fontSize: 24)),
          ),
        ),
        AnimatedBuilder(
          animation: _dotAnimation,
          builder: (context, child) => Padding(
            padding: EdgeInsets.symmetric(horizontal: _dotAnimation.value / 2),
            child: const Text('•', style: TextStyle(fontSize: 24)),
          ),
        ),
        AnimatedBuilder(
          animation: _dotAnimation,
          builder: (context, child) => Padding(
            padding: EdgeInsets.symmetric(horizontal: _dotAnimation.value / 2),
            child: const Text('•', style: TextStyle(fontSize: 24)),
          ),
        ),
      ],
    );
  }
}
