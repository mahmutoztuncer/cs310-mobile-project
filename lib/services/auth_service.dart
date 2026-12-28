import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth, User;
import 'package:firebase_core/firebase_core.dart' show FirebaseException;

import '../models/user_model.dart';
import 'user_service.dart';

typedef RegistrationProfile = ({String fullName, String studentId});

class AuthService {
  AuthService({FirebaseAuth? auth, UserService? users})
    : _auth = auth ?? FirebaseAuth.instance,
      _users = users ?? UserService();

  final FirebaseAuth _auth;
  final UserService _users;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<User> signUp(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return result.user!;
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> clearSessionCache() => _users.clearSessionCache();

  Future<RegistrationProfile?> readProfile(String uid) async {
    final user = await _users.getUser(uid);
    return user == null
        ? null
        : (fullName: user.fullName, studentId: user.studentId);
  }

  Future<void> createProfile(User user, RegistrationProfile profile) =>
      _users.createUser(
        UserModel(
          uid: user.uid,
          email: user.email!,
          fullName: profile.fullName,
          studentId: profile.studentId,
        ),
      );

  Future<void> updateProfile(String uid, RegistrationProfile profile) =>
      _users.updateProfile(
        uid,
        fullName: profile.fullName,
        studentId: profile.studentId,
      );

  static String errorMessage(Object error, String fallback) {
    if (error is TimeoutException) {
      return 'Check your connection and try again.';
    }
    return switch (error is FirebaseException ? error.code : null) {
      'invalid-credential' ||
      'user-not-found' ||
      'wrong-password' => 'The email or password is incorrect.',
      'email-already-in-use' => 'An account already exists with this email.',
      'weak-password' => 'Choose a stronger password.',
      'invalid-email' => 'Enter a valid university email.',
      'network-request-failed' ||
      'unavailable' ||
      'deadline-exceeded' => 'Check your connection and try again.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'user-disabled' => 'This account has been disabled.',
      'operation-not-allowed' =>
        'Email and password authentication is unavailable.',
      _ => fallback,
    };
  }
}
