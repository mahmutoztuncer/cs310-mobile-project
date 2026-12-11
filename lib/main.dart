import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'providers/announcement_provider.dart';
import 'providers/theme_provider.dart';
import 'routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  final prefs = await SharedPreferences.getInstance();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(prefs)),
        // Created lazily: starts listening to Firestore the first time
        // a screen (Home) reads it, i.e. after login.
        ChangeNotifierProvider(create: (_) => AnnouncementProvider()),
      ],
      child: const CoSUtudyApp(),
    ),
  );
}

class CoSUtudyApp extends StatelessWidget {
  const CoSUtudyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilds MaterialApp whenever the user switches between light and dark mode.
    final themeMode = context.watch<ThemeProvider>().mode;

    return MaterialApp(
      title: 'CoSUtudy',
      debugShowCheckedModeBanner: false,
      theme: ThemeProvider.buildTheme(Brightness.light),
      darkTheme: ThemeProvider.buildTheme(Brightness.dark),
      themeMode: themeMode,
      initialRoute: AppRoutes.login,
      routes: AppRoutes.routes,
    );
  }
}
