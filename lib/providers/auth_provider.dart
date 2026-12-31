import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

enum AuthStatus {
  checking,
  signedOut,
  needsProfile,
  signedIn,
  unavailable,
  cacheCleanupFailed,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _listen();
  }

  final AuthService _service;
  static const _requestTimeout = Duration(seconds: 15);
  StreamSubscription<User?>? _subscription;
  AuthStatus _status = AuthStatus.checking;
  User? _user;
  RegistrationProfile? _profile;
  bool _busy = false;
  bool _registering = false;
  bool _disposed = false;
  int _sessionVersion = 0;

  AuthStatus get status => _status;
  bool get isBusy => _busy;
  String? get uid => _user?.uid;
  String? get email => _user?.email;
  String? get displayName => _profile?.fullName ?? _user?.displayName;
  String? get photoUrl => _user?.photoURL;
  String? get studentId => _profile?.studentId;

  void _listen() {
    _subscription = _service.authStateChanges.listen(
      (user) {
        if (!_registering) unawaited(_loadSession(user));
      },
      onError: (Object error) {
        _sessionVersion++;
        _status = AuthStatus.unavailable;
        _notify();
      },
    );
  }

  Future<void> _loadSession(User? user) async {
    if (_disposed) return;
    final version = ++_sessionVersion;
    _user = user;
    _profile = null;
    _status = AuthStatus.checking;
    _notify();
    if (user == null) {
      // Also runs on a signed-out launch if the app was closed during logout.
      try {
        await _service.clearSessionCache();
        if (_disposed || version != _sessionVersion) return;
        _status = AuthStatus.signedOut;
      } catch (_) {
        if (_disposed || version != _sessionVersion) return;
        _status = AuthStatus.cacheCleanupFailed;
      }
      _notify();
      return;
    }

    try {
      final profile = await _service
          .readProfile(user.uid)
          .timeout(_requestTimeout);
      if (_disposed || version != _sessionVersion) return;
      _profile = profile;
      _status = profile == null ? AuthStatus.needsProfile : AuthStatus.signedIn;
    } catch (_) {
      if (_disposed || version != _sessionVersion) return;
      _status = AuthStatus.unavailable;
    }
    _notify();
  }

  Future<void> retrySession() async {
    if (_status == AuthStatus.cacheCleanupFailed) {
      await _loadSession(null);
      return;
    }
    _status = AuthStatus.checking;
    _notify();
    await _subscription?.cancel();
    if (!_disposed) _listen();
  }

  Future<void> signIn(String email, String password) => _run(
    () => _service
        .signIn(email.trim().toLowerCase(), password)
        .timeout(_requestTimeout),
  );

  Future<void> signUp(
    String email,
    String password,
    RegistrationProfile profile,
  ) => _run(() async {
    _registering = true;
    try {
      final user = await _service
          .signUp(email.trim().toLowerCase(), password)
          .timeout(_requestTimeout);
      try {
        await _service.createProfile(user, profile).timeout(_requestTimeout);
      } catch (_) {
        // The Firebase account already exists. The gate allows profile recovery.
      }
    } finally {
      _registering = false;
      final user = _service.currentUser;
      if (user != null) await _loadSession(user);
    }
  });

  Future<void> completeProfile(RegistrationProfile profile) => _run(() async {
    final user = _user;
    if (user == null) return;
    await _service.createProfile(user, profile).timeout(_requestTimeout);
    await _loadSession(_service.currentUser);
  });

  Future<void> updateProfile(RegistrationProfile profile) => _run(() async {
    final uid = _user?.uid;
    if (uid == null || _status != AuthStatus.signedIn) {
      throw StateError('You must be signed in to edit your profile.');
    }
    final version = _sessionVersion;
    final updated = (
      fullName: profile.fullName.trim(),
      studentId: profile.studentId.trim(),
    );
    await _service.updateProfile(uid, updated);
    if (!_disposed && version == _sessionVersion) {
      _profile = updated;
    }
  });

  Future<void> signOut() => _run(_service.signOut);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || _disposed) return;
    _busy = true;
    _notify();
    try {
      await action();
    } finally {
      _busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
