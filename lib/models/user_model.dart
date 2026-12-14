class UserModel {
  final String id; // Firebase Auth uid
  final String fullName;
  final String email;
  final String anonymousId;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.anonymousId,
  });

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
