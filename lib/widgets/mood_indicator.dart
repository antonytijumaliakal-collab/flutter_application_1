import 'package:flutter/material.dart';
import '../utils/design_constants.dart';

/// Animated indicator circle for displaying mood or craving intensity.
class MoodIndicator extends ImplicitlyAnimatedWidget {
  final int intensity; // 1-10
  final bool isCraving;

  const MoodIndicator({
    super.key,
    required this.intensity,
    this.isCraving = false,
    super.curve = Curves.easeInOut,
    super.duration = const Duration(milliseconds: 500),
  });

  @override
  AnimatedWidgetBaseState<MoodIndicator> createState() => _MoodIndicatorState();
}

class _MoodIndicatorState extends AnimatedWidgetBaseState<MoodIndicator> {
  ColorTween? _colorTween;

  Color _baseColor(int intensity) {
    if (widget.isCraving) {
      return intensity >= 7 ? Colors.redAccent : Colors.yellow;
    }
    if (intensity <= 3) return DesignConstants.moodLow;
    if (intensity <= 6) return DesignConstants.moodNeutral;
    return DesignConstants.moodGood;
  }

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _colorTween =
        visitor(
              _colorTween,
              _baseColor(widget.intensity),
              (value) => ColorTween(begin: value as Color),
            )
            as ColorTween?;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: _colorTween?.evaluate(animation) ?? _baseColor(widget.intensity),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
    );
  }
}
