import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cosutudy/main.dart';
import 'package:cosutudy/providers/theme_provider.dart';

void main() {
  testWidgets('App starts on the Log In screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeProvider(prefs),
        child: const CoSUtudyApp(),
      ),
    );
    expect(find.text('Log In'), findsWidgets);
  });
}
