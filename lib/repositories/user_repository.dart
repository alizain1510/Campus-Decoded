import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_model.dart';

// Reads and writes the "users" and "anonymousIds" collections in Firestore
class UserRepository {
  static final UserRepository instance = UserRepository._();
  UserRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Loads the user's profile. If it does not exist yet (first login),
  // it is created with a new anonymous ID.
  Future<UserModel> getOrCreateProfile({
    required String uid,
    required String fullName,
    required String email,
  }) async {
    final ref = _db.collection('users').doc(uid);
    final doc = await ref.get();

    if (doc.exists) {
      return UserModel.fromMap(uid, doc.data()!);
    }

    final anonymousId = await _generateAnonymousId();
    final data = {
      'fullName': fullName,
      'email': email,
      'anonymousId': anonymousId,
      'createdAt': Timestamp.now(),
    };
    await ref.set(data);
    return UserModel.fromMap(uid, data);
  }

  // Saves this phone's push notification ID in the user's private profile
  Future<void> saveFcmId(String uid, String fid) async {
    await _db.collection('users').doc(uid).set({
      'fcmId': fid,
    }, SetOptions(merge: true));
  }

  // true if this account has a document in "admins" (added by hand in the
  // Firebase console). Any error counts as "not an admin".
  Future<bool> isAdmin(String uid) async {
    try {
      final doc = await _db.collection('admins').doc(uid).get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  // true if the admin removed this student
  Future<bool> isRemoved(String uid) async {
    final doc = await _db.collection('bannedUsers').doc(uid).get();
    return doc.exists;
  }

  // Remembers when the student last opened the app (admin "active users")
  Future<void> markActive(String uid) async {
    await _db.collection('users').doc(uid).set({
      'lastActiveAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // Makes an ID like anonymous48371 and reserves it so nobody else gets it
  Future<String> _generateAnonymousId() async {
    final random = Random();
    while (true) {
      final id = 'anonymous${10000 + random.nextInt(90000)}';
      final ref = _db.collection('anonymousIds').doc(id);

      final reserved = await _db.runTransaction<bool>((tx) async {
        final snap = await tx.get(ref);
        if (snap.exists) return false; // already taken, try another
        tx.set(ref, {'createdAt': Timestamp.now()});
        return true;
      });

      if (reserved) return id;
    }
  }
}
