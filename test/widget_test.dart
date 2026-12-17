import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_student_planner_app/screens/auth_screen.dart';

void main() {
  testWidgets('local sign-in screen exposes registration flow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AuthScreen(onAuthenticated: _ignoreAuthentication),
      ),
    );

    expect(find.text('Welcome back'), findsOneWidget);
    await tester.ensureVisible(find.text('New here? Create an account'));
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
  });
}

void _ignoreAuthentication(Map<String, Object?> user, bool remember) {}
