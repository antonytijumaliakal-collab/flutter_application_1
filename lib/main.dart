import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/chatbot/chatbot_screen.dart';
import 'screens/welcome_screen.dart';
import 'utils/design_constants.dart';

void main() {
  runApp(const ProviderScope(child: SobHerApp()));
}

class SobHerApp extends StatefulWidget {
  const SobHerApp({super.key});

  @override
  State<SobHerApp> createState() => _SobHerAppState();
}

class _SobHerAppState extends State<SobHerApp> {
  bool _showWelcome = true;

  void _handleContinue() {
    setState(() {
      _showWelcome = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SobHer',
      theme: ThemeData(
        primaryColor: const Color.fromARGB(255, 222, 181, 224),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 232, 124, 205),
        ),
        scaffoldBackgroundColor: DesignConstants.backgroundLight,
        textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 16)),
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: _showWelcome
          ? WelcomeScreen(onContinue: _handleContinue)
          : const ChatbotScreen(), // show chatbot by default so it's visible immediately
    );
  }
}
