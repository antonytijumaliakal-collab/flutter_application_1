import 'package:flutter/material.dart';

/// Central place for colors, text styles and other constants used throughout UI.
class DesignConstants {
  static const Color primary = Color(0xFF6C63FF);
  static const Color accent = Color(0xFFFFC107);
  static const Color backgroundLight = Color(0xFFF5F5F5);
  static const Color backgroundDark = Color(0xFF303030);
  static const Color moodGood = Color(0xFF81C784);
  static const Color moodNeutral = Color(0xFFFFF176);
  static const Color moodLow = Color(0xFFE57373);
  static const double borderRadius = 12.0;

  static TextStyle headerStyle = const TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: primary,
  );

  static TextStyle bodyStyle = const TextStyle(fontSize: 16);
}
