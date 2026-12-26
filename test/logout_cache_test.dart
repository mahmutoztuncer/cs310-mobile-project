import 'dart:async';

import 'package:cosutudy/providers/announcement_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'account_test_app.dart';

void main() {
  testWidgets('Logout clears the cache before another account can sign in', (
    tester,
  ) async {
    final cacheCleanup = Completer<void>();
    var cleanupCalls = 0;
    final auth = restoredTestAccount()
      ..onClearSessionCache = () {
        cleanupCalls++;
        return cacheCleanup.future;
      };
    await tester.pumpWidget(await accountTestApp(auth: auth));
    await tester.pumpAndSettle();
    final navigation = find.byType(BottomNavigationBar);
    final firstAnnouncements = tester
        .element(navigation)
        .read<AnnouncementProvider>();
    await tester.tap(find.byIcon(Icons.person_outline).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Log Out'));
    await tester.tap(find.text('Log Out'));
    await tester.pump();

    expect(auth.currentUser, isNull);
    expect(cleanupCalls, 1);
    expect(navigation, findsNothing);
    expect(find.widgetWithText(FilledButton, 'Log In'), findsNothing);

    cacheCleanup.complete();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final login = find.widgetWithText(FilledButton, 'Log In');
    expect(login, findsOneWidget);
    expect(navigation, findsNothing);
    expect(Navigator.of(tester.element(login)).canPop(), isFalse);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'another@sabanciuniv.edu');
    await tester.enterText(fields.at(1), 'secret123');
    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.pumpAndSettle();
    expect(auth.currentUser?.email, 'another@sabanciuniv.edu');
    expect(
      tester.element(navigation).read<AnnouncementProvider>(),
      isNot(same(firstAnnouncements)),
    );
  });

  testWidgets('A signed-out launch blocks login until cache cleanup succeeds', (
    tester,
  ) async {
    var cleanupCalls = 0;
    final auth = TestAuthService()
      ..onClearSessionCache = () async {
        if (++cleanupCalls == 1) throw StateError('Local cache locked');
      };
    await tester.pumpWidget(await accountTestApp(auth: auth));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not clear local account data. Tap Retry.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Log In'), findsNothing);

    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(cleanupCalls, 2);
    expect(find.widgetWithText(FilledButton, 'Log In'), findsOneWidget);
  });
}
