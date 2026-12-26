import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

class UserService {
  UserService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Drops local documents and queued writes before another account can sign in.
  Future<void> clearSessionCache() async {
    await _db.terminate();
    await _db.clearPersistence();
  }

  DocumentReference<Map<String, dynamic>> _profile(String uid) =>
      _db.collection('users').doc(uid);

  /// Creates the profile after signup. A retry preserves the existing profile.
  Future<void> createUser(UserModel user) {
    final ref = _profile(user.uid);

    return _db.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        transaction.set(ref, user.toMap());
      }
    });
  }

  Future<UserModel?> getUser(String uid) async {
    final snapshot = await _profile(uid).get();
    final data = snapshot.data();
    return data == null ? null : UserModel.fromMap(snapshot.id, data);
  }

  /// Updates editable profile fields while preserving the account email.
  Future<void> updateProfile(
    String uid, {
    required String fullName,
    required String studentId,
  }) =>
      _profile(uid)
          .update({'fullName': fullName.trim(), 'studentId': studentId.trim()});
}
