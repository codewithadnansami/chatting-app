import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chat_app/app.dart';

void main() {
  testWidgets('Chat app loads successfully', (WidgetTester tester) async {
    // Build the app
    await tester.pumpWidget(const MyApp());

    // Verify MaterialApp exists
    expect(find.byType(MaterialApp), findsOneWidget);

    // Verify no crashes on launch
    expect(find.byType(Scaffold), findsWidgets);
  });
}
