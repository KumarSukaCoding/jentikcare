// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:jentikcare_final/main.dart';

void main() {
  testWidgets('shows the login page when the user is logged out', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const JentikCareApp(loggedIn: false));

    expect(find.text('JentikCare'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Belum punya akun?'), findsOneWidget);
  });

  testWidgets('shows local account registration form', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const JentikCareApp(loggedIn: false));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Buat akun lokal'), findsOneWidget);
    expect(find.text('Ulangi password'), findsOneWidget);
  });
}
