import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/comment_model.dart';
import '../models/user_model.dart';

// Reads and writes the comments of a post: posts/{postId}/comments.
// The Firestore rules check that a comment uses my own userId and
// anonymousId, and that I only delete my own comments.
class CommentRepository {
  static final CommentRepository instance = CommentRepository._();
  CommentRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _comments(String postId) {
    return _db.collection('posts').doc(postId).collection('comments');
  }

  // Every comment and reply of the post, oldest first
  Future<List<CommentModel>> getComments(String postId) async {
    final snapshot = await _comments(postId).orderBy('createdAt').get();
    return snapshot.docs.map((doc) => CommentModel.fromDoc(doc)).toList();
  }

  // How many comments and replies the post has (for the feed's chip).
  // count() reads no documents, so it is cheap even for long discussions.
  Future<int> getCommentCount(String postId) async {
    final result = await _comments(postId).count().get();
    return result.count ?? 0;
  }

  // parentId: null for a comment, the top-level comment's id for a reply
  Future<void> addComment({
    required String postId,
    required UserModel user,
    required String content,
    String? parentId,
  }) async {
    await _comments(postId).add({
      'userId': user.id,
      'anonymousId': user.anonymousId, // never the name or email
      'content': content,
      'createdAt': FieldValue.serverTimestamp(), // the rules check this
      'parentId': parentId,
    });
  }

  Future<void> deleteComment(String postId, String commentId) async {
    await _comments(postId).doc(commentId).delete();
  }
}
