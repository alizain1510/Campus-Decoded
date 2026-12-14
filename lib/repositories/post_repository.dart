import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post_model.dart';
import '../models/user_model.dart';

// Reads and writes the "posts" collection in Firestore (CRUD).
// The rule "only the owner can edit or delete" is checked in HomeController
// (and again by the Firestore security rules on the server).
class PostRepository {
  static final PostRepository instance = PostRepository._();
  PostRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // READ: newest posts first
  Future<List<PostModel>> getPosts() async {
    final snapshot = await _db
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) => PostModel.fromDoc(doc)).toList();
  }

  // CREATE: only the anonymous ID is saved, never the name or email
  Future<void> createPost(UserModel user, String content) async {
    await _db.collection('posts').add({
      'userId': user.id,
      'anonymousId': user.anonymousId,
      'content': content,
      'createdAt': Timestamp.now(),
    });
  }

  // UPDATE
  Future<void> updatePost(String postId, String newContent) async {
    await _db.collection('posts').doc(postId).update({'content': newContent});
  }

  // DELETE
  Future<void> deletePost(String postId) async {
    await _db.collection('posts').doc(postId).delete();
  }

  // How many posts one user has written (used on Profile)
  Future<int> getPostCountByUser(String userId) async {
    final result = await _db
        .collection('posts')
        .where('userId', isEqualTo: userId)
        .count()
        .get();
    return result.count ?? 0;
  }
}
