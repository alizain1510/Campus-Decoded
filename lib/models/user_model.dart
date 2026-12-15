class UserModel {
  final String id; // Firebase Auth uid
  final String fullName;
  final String email;
  final String anonymousId;
  final bool isAdmin; // true only for the admin account (opens Admin Panel)

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.anonymousId,
    this.isAdmin = false,
  });

  // The admin has no student profile or anonymous ID
  factory UserModel.admin(String uid, String email) {
    return UserModel(
      id: uid,
      fullName: 'Admin',
      email: email,
      anonymousId: 'Admin',
      isAdmin: true,
    );
  }

  // Converts a Firestore document into a UserModel
  factory UserModel.fromMap(String id, Map<String, dynamic> map) {
    return UserModel(
      id: id,
      fullName: map['fullName'] ?? '',
      email: map['email'] ?? '',
      anonymousId: map['anonymousId'] ?? '',
    );
  }
}
