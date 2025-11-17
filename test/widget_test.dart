// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:seku_dual/main.dart';

void main() {
  testWidgets('Seku Dual app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const SekuDualApp());

    // Verify that the app title is present
    expect(find.text('Seku Dual'), findsOneWidget);

    // Verify that we have the import and download buttons
    expect(find.text('Import CSV'), findsOneWidget);
    expect(find.text('Download'), findsOneWidget);
  });
}
