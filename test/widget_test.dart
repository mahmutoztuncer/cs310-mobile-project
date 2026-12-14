import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'account_test_app.dart';

void main() {
  testWidgets('App starts on the Log In screen', (WidgetTester tester) async {
    await tester.pumpWidget(await accountTestApp());
    await tester.pumpAndSettle();
    expect(find.text('Log In'), findsWidgets);
  });

  testWidgets('A restored session goes straight to Home', (tester) async {
    await tester.pumpWidget(await accountTestApp(auth: restoredTestAccount()));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.text('Log In'), findsNothing);
  });
}
