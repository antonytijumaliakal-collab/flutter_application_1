// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('HomeScreen shows navigation labels after welcome', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: SobHerApp()));

    // welcome screen should appear first
    expect(find.text('Welcome to SobHer'), findsOneWidget);
    // tap get started
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    // After the welcome screen we now route directly to the chatbot,
    // so verify the chatbot title is shown instead of the bottom navigation.
    expect(find.text('Support Chatbot'), findsOneWidget);
  });
}
