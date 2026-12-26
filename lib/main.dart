import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'providers/announcement_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'routes.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/sign_up_screen.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(prefs)),
        ChangeNotifierProvider(create: (_) => AuthProvider(AuthService())),
      ],
      child: const CoSUtudyApp(),
    ),
  );
}

class CoSUtudyApp extends StatelessWidget {
  const CoSUtudyApp({super.key, this.createAnnouncementProvider});

  final AnnouncementProvider Function()? createAnnouncementProvider;

  @override
  Widget build(BuildContext context) {
    // Rebuilds MaterialApp whenever the user switches between light and dark mode.
    final themeMode = context.watch<ThemeProvider>().mode;
    final auth = context.watch<AuthProvider>();
    final status = auth.status;
    final app = MaterialApp(
      // Each auth state owns its route stack, including any open dialogs.
      key: ValueKey((status, auth.uid)),
      title: 'CoSUtudy',
      debugShowCheckedModeBanner: false,
      theme: ThemeProvider.buildTheme(Brightness.light),
      darkTheme: ThemeProvider.buildTheme(Brightness.dark),
      themeMode: themeMode,
      home: switch (status) {
        AuthStatus.checking => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        AuthStatus.signedOut => const LoginScreen(),
        AuthStatus.needsProfile => const SignUpScreen(profileOnly: true),
        AuthStatus.signedIn => const MainShell(),
        AuthStatus.unavailable ||
        AuthStatus.cacheCleanupFailed => const _SessionError(),
      },
      routes: switch (status) {
        AuthStatus.signedIn => {
          AppRoutes.details: AppRoutes.routes[AppRoutes.details]!,
          AppRoutes.create: AppRoutes.routes[AppRoutes.create]!,
        },
        AuthStatus.signedOut => {
          AppRoutes.signUp: AppRoutes.routes[AppRoutes.signUp]!,
        },
        _ => const {},
      },
    );

    if (status != AuthStatus.signedIn) return app;
    return ChangeNotifierProvider(
      key: ValueKey(auth.uid),
      create: (_) =>
          createAnnouncementProvider?.call() ?? AnnouncementProvider(),
      child: app,
    );
  }
}

class _SessionError extends StatelessWidget {
  const _SessionError();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                auth.status == AuthStatus.cacheCleanupFailed
                    ? 'Could not clear local account data. Tap Retry.'
                    : 'Could not load your account. Check your connection.',
              ),
              FilledButton(
                onPressed: auth.retrySession,
                child: const Text('Retry'),
              ),
              if (auth.uid != null)
                TextButton(
                  onPressed: auth.isBusy
                      ? null
                      : () async {
                          try {
                            await auth.signOut();
                          } catch (_) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Could not log out.'),
                              ),
                            );
                          }
                        },
                  child: const Text('Log Out'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
