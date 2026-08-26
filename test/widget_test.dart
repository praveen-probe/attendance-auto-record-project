// Repogent smoke tests.
//
// These tests verify the app's top-level widgets render correctly without
// requiring a live Firebase connection. The `FirebaseErrorScreen` is a pure
// widget (no Firebase dependency) and is the safest unit to test in isolation.

import 'package:flutter_test/flutter_test.dart';

import 'package:auto_proximity_attendance/main.dart';

void main() {
  testWidgets('FirebaseErrorScreen renders setup guidance', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const FirebaseErrorScreen(error: 'test-error-detail'),
    );

    // The error screen should show the title and setup steps.
    expect(find.text('Firebase Not Configured'), findsOneWidget);
    expect(find.text('Repogent'), findsOneWidget);
    expect(find.text('Setup Steps:'), findsOneWidget);
    expect(find.text('test-error-detail'), findsOneWidget);

    // The five setup steps should be present.
    expect(find.text('1.'), findsOneWidget);
    expect(find.text('2.'), findsOneWidget);
    expect(find.text('3.'), findsOneWidget);
    expect(find.text('4.'), findsOneWidget);
    expect(find.text('5.'), findsOneWidget);
  });

  testWidgets('FirebaseErrorScreen shows error details section', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const FirebaseErrorScreen(error: 'firebase/network-request-failed'),
    );

    // The error details label and the raw error message should be visible.
    expect(find.text('Error Details'), findsOneWidget);
    expect(find.text('firebase/network-request-failed'), findsOneWidget);
  });
}
