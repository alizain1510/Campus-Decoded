import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/post_model.dart';
import '../models/post_tag_model.dart';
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

  // Posts tagged with this teacher, newest first
  Future<List<PostModel>> getPostsAboutTeacher(String teacherId) {
    return _getPostsWhere('teacherId', teacherId);
  }

  // Posts tagged with this course, newest first
  Future<List<PostModel>> getPostsAboutCourse(String courseName) {
    return _getPostsWhere('courseName', courseName);
  }

  // Sorted here in the app instead of with orderBy, because where + orderBy
  // on two different fields would need an extra Firestore index
  Future<List<PostModel>> _getPostsWhere(String field, String value) async {
    final snapshot = await _db
        .collection('posts')
        .where(field, isEqualTo: value)
        .get();
    final posts = snapshot.docs.map((doc) => PostModel.fromDoc(doc)).toList();
    posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return posts;
  }

  // CREATE: only the anonymous ID is saved, never the name or email.
  // The tag (teacher / course) is optional.
  Future<void> createPost(
    UserModel user,
    String content, {
    PostTagModel tag = const PostTagModel(),
  }) async {
    await _db.collection('posts').add({
      'userId': user.id,
      'anonymousId': user.anonymousId,
      'content': content,
      'createdAt': Timestamp.now(),
      ...tag.toMap(),
    });
  }

  // UPDATE
  Future<void> updatePost(String postId, String newContent) async {
    await _db.collection('posts').doc(postId).update({'content': newContent});
  }

  // DELETE
  // Firestore does not delete a post's sub-collections by itself, so its
  // comments and votes are deleted first, one by one, and the post LAST
  // (the rules check "am I the post's owner?" by reading the post).
  // If this stops halfway, the post is still there: deleting again finishes.
  Future<void> deletePost(String postId) async {
    final post = _db.collection('posts').doc(postId);
    for (final name in ['votes', 'commentVotes', 'comments']) {
      final snapshot = await post.collection(name).get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    }
    await post.delete();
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
