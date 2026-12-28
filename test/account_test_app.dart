import 'dart:async';

import 'package:cosutudy/main.dart';
import 'package:cosutudy/models/announcement.dart';
import 'package:cosutudy/providers/announcement_provider.dart';
import 'package:cosutudy/providers/auth_provider.dart';
import 'package:cosutudy/providers/theme_provider.dart';
import 'package:cosutudy/services/announcement_service.dart';
import 'package:cosutudy/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuthException, User;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestUser extends Fake implements User {
  _TestUser(this.email);

  @override
  final String email;
  @override
  String get uid => email;
}

class TestAuthService extends Fake implements AuthService {
  TestAuthService({this.currentUser, this.profile});

  final _changes = StreamController<User?>.broadcast(sync: true);
  RegistrationProfile? profile;
  FirebaseAuthException? signInError;
  bool stallSignIn = false;
  bool stallSignUp = false;
  bool failNextProfileWrite = false;
  bool failNextProfileUpdate = false;
  Future<void> Function()? onClearSessionCache;

  @override
  User? currentUser;

  @override
  Stream<User?> get authStateChanges async* {
    yield currentUser;
    yield* _changes.stream;
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (stallSignIn) return Completer<void>().future;
    if (signInError case final error?) throw error;
    currentUser = _TestUser(email);
    _changes.add(currentUser);
  }

  @override
  Future<User> signUp(String email, String password) async {
    if (stallSignUp) return Completer<User>().future;
    final user = _TestUser(email);
    currentUser = user;
    _changes.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    currentUser = null;
    _changes.add(null);
  }

  @override
  Future<void> clearSessionCache() async {
    await onClearSessionCache?.call();
  }

  @override
  Future<RegistrationProfile?> readProfile(String uid) async => profile;

  @override
  Future<void> createProfile(User user, RegistrationProfile profile) async {
    if (failNextProfileWrite) {
      failNextProfileWrite = false;
      throw StateError('Profile write failed');
    }
    this.profile ??= profile;
  }

  @override
  Future<void> updateProfile(String uid, RegistrationProfile profile) async {
    if (uid != currentUser?.uid || failNextProfileUpdate) {
      failNextProfileUpdate = false;
      throw StateError('Profile update failed');
    }
    this.profile = profile;
  }
}

class _TestAnnouncementService extends Fake implements AnnouncementService {
  @override
  Stream<List<Announcement>> watchAnnouncements() => Stream.value([]);
}

const testProfile = (fullName: 'Test Student', studentId: '34567');

TestAuthService restoredTestAccount() => TestAuthService(
  currentUser: _TestUser('test@sabanciuniv.edu'),
  profile: testProfile,
);

Future<Widget> accountTestApp({
  bool dark = false,
  TestAuthService? auth,
}) async {
  SharedPreferences.setMockInitialValues({'isDarkMode': dark});
  final prefs = await SharedPreferences.getInstance();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider(prefs)),
      ChangeNotifierProvider(
        create: (_) => AuthProvider(auth ?? TestAuthService()),
      ),
    ],
    child: CoSUtudyApp(
      createAnnouncementProvider: () =>
          AnnouncementProvider(service: _TestAnnouncementService()),
    ),
  );
}
