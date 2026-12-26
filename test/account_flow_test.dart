import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cosutudy/screens/account_widgets.dart';

import 'account_test_app.dart';

void main() {
  test('University email, student ID and password validation', () {
    expect(AccountValidation.email(' user@SABANCIUNIV.EDU '), isNull);
    for (final invalid in [
      '',
      'a@gmail.com',
      'a b@sabanciuniv.edu',
      'a@@sabanciuniv.edu',
    ]) {
      expect(AccountValidation.email(invalid), isNotNull);
    }
    expect(AccountValidation.studentId('12345'), isNull);
    expect(AccountValidation.studentId('12a'), isNotNull);
    expect(AccountValidation.password('12345'), isNotNull);
    expect(AccountValidation.password('123456'), isNull);
    expect(AccountValidation.requiredText('  '), isNotNull);
  });

  testWidgets('Login rejects invalid credentials and opens Home on success', (
    tester,
  ) async {
    final auth = TestAuthService(profile: testProfile)
      ..signInError = FirebaseAuthException(code: 'invalid-credential');
    await tester.pumpWidget(await accountTestApp(auth: auth));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your Sabancı University email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@sabanciuniv.edu',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'demo123');
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).at(1))
          .controller!
          .text,
      'demo123',
    );
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Log In'));
    await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
    await tester.pumpAndSettle();
    expect(find.text('The email or password is incorrect.'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
    auth.signInError = null;
    await tester.tap(find.widgetWithText(FilledButton, 'Log In'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });

  testWidgets('Sign up, profile, activity navigation and logout', (
    tester,
  ) async {
    await tester.pumpWidget(await accountTestApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.tap(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Test Student');
    await tester.enterText(fields.at(1), '34567');
    await tester.enterText(fields.at(2), 'test@sabanciuniv.edu');
    await tester.enterText(fields.at(3), 'secret123');
    await tester.enterText(fields.at(4), 'different');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);
    await tester.enterText(fields.at(4), 'secret123');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Up'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline).last);
    await tester.pumpAndSettle();
    expect(find.text('Test Student'), findsNWidgets(2));
    expect(find.text('34567'), findsOneWidget);
    await tester.ensureVisible(find.text('Created'));
    await tester.tap(find.text('Created'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      1,
    );
    await tester.tap(find.byIcon(Icons.person_outline).last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Log Out'));
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Log In'), findsOneWidget);
    expect(Navigator.of(tester.element(find.byType(Form))).canPop(), isFalse);
  });

  testWidgets(
    'Login validates malformed email and allows retry after timeout',
    (tester) async {
      final auth = TestAuthService(profile: testProfile)..stallSignIn = true;
      await tester.pumpWidget(await accountTestApp(auth: auth));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      final submit = find.byType(FilledButton);
      await tester.enterText(fields.at(0), 'student@@sabanciuniv.edu');
      await tester.enterText(fields.at(1), 'secret123');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Enter your Sabancı University email.'), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);

      await tester.enterText(fields.at(0), 'student@sabanciuniv.edu');
      await tester.tap(submit);
      await tester.pump();
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.text('Check your connection and try again.'), findsOneWidget);
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);

      auth.stallSignIn = false;
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.byType(BottomNavigationBar), findsOneWidget);
    },
  );

  testWidgets('Sign up keeps the form editable after a network timeout', (
    tester,
  ) async {
    final auth = TestAuthService()..stallSignUp = true;
    await tester.pumpWidget(await accountTestApp(auth: auth));
    await tester.pumpAndSettle();
    final signUp = find.widgetWithText(TextButton, 'Sign Up');
    await tester.ensureVisible(signUp);
    await tester.tap(signUp);
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), testProfile.fullName);
    await tester.enterText(fields.at(1), testProfile.studentId);
    await tester.enterText(fields.at(2), 'student@sabanciuniv.edu');
    await tester.enterText(fields.at(3), 'secret123');
    await tester.enterText(fields.at(4), 'secret123');
    final submit = find.byType(FilledButton);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(find.text('Check your connection and try again.'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    expect(
      tester.widget<TextFormField>(fields.at(2)).controller!.text,
      'student@sabanciuniv.edu',
    );
  });

  testWidgets('Profile editing validates, retries and refreshes account info', (
    tester,
  ) async {
    final auth = restoredTestAccount()..failNextProfileUpdate = true;
    await tester.pumpWidget(await accountTestApp(auth: auth));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.person_outline).last);
    await tester.pumpAndSettle();
    final edit = find.text('Edit Profile');
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    final save = find.text('Save Changes');
    await tester.enterText(fields.at(0), '  Updated Student  ');
    await tester.enterText(fields.at(1), 'abc');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('Enter a numeric student ID.'), findsOneWidget);

    await tester.enterText(fields.at(1), ' 00123 ');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.text('Could not save your changes. Please try again.'),
      findsOneWidget,
    );
    expect(auth.profile, testProfile);

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(auth.profile, (fullName: 'Updated Student', studentId: '00123'));
    expect(find.text('Updated Student'), findsNWidgets(2));
    expect(find.text('00123'), findsOneWidget);
    expect(find.text('Profile updated.'), findsOneWidget);
  });

  testWidgets('Narrow dark layout handles signup and back navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(await accountTestApp(dark: true));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.tap(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Log In'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('An incomplete registration can finish setting up its profile', (
    tester,
  ) async {
    final auth = TestAuthService()..failNextProfileWrite = true;
    await auth.signUp('test@sabanciuniv.edu', 'secret123');
    await tester.pumpWidget(await accountTestApp(auth: auth));
    await tester.pumpAndSettle();
    expect(find.text('Finish setting up your profile'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), testProfile.fullName);
    await tester.enterText(fields.at(1), testProfile.studentId);
    final save = find.widgetWithText(FilledButton, 'Save Profile');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.text('Could not save your profile. Please try again.'),
      findsOneWidget,
    );
    expect(find.byType(BottomNavigationBar), findsNothing);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(auth.profile, testProfile);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });
}
