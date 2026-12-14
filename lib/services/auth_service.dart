import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show FirebaseAuth, FirebaseAuthException, User;

typedef RegistrationProfile = ({String fullName, String studentId});

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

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

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) =>
      _firestore.collection('users').doc(uid);

  // These two methods are the integration point for the shared UserService.
  Future<RegistrationProfile?> readProfile(String uid) async {
    final snapshot = await _userDocument(uid).get();
    final data = snapshot.data();
    if (data == null) {
      if (snapshot.metadata.isFromCache) {
        throw StateError('Profile existence could not be verified offline.');
      }
      return null;
    }
    return (
      fullName: data['fullName'] as String,
      studentId: data['studentId'] as String,
    );
  }

  Future<void> createProfile(User user, RegistrationProfile profile) async {
    final document = _userDocument(user.uid);
    await _firestore.runTransaction((transaction) async {
      if ((await transaction.get(document)).exists) return;
      transaction.set(document, {
        'uid': user.uid,
        'email': user.email,
        'fullName': profile.fullName,
        'studentId': profile.studentId,
      });
    });
  }

  static String errorMessage(Object error, String fallback) {
    return switch (error is FirebaseAuthException ? error.code : null) {
      'invalid-credential' ||
      'user-not-found' ||
      'wrong-password' => 'The email or password is incorrect.',
      'email-already-in-use' => 'An account already exists with this email.',
      'weak-password' => 'Choose a stronger password.',
      'invalid-email' => 'Enter a valid university email.',
      'network-request-failed' => 'Check your connection and try again.',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'user-disabled' => 'This account has been disabled.',
      'operation-not-allowed' =>
        'Email and password authentication is unavailable.',
      _ => fallback,
    };
  }
}
