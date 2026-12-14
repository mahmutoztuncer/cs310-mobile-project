/// Profile data stored in Firestore at users/{uid}.
class UserModel {
  const UserModel({
    required this.uid,
    required this.fullName,
    required this.studentId,
    required this.email,
  });

  final String uid;
  final String fullName;
  final String studentId;
  final String email;

  /// The document ID is the Firebase Auth UID.
  factory UserModel.fromMap(String uid, Map<String, dynamic> data) {
    return UserModel(
      uid: uid,
      fullName: data['fullName'] as String,
      studentId: data['studentId'] as String,
      email: data['email'] as String,
    );
  }

  Map<String, dynamic> toMap() => {
    'fullName': fullName,
    'studentId': studentId,
    'email': email,
  };
}
