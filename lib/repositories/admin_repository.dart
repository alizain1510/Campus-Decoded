import 'package:cloud_firestore/cloud_firestore.dart';

import 'post_repository.dart';

// Numbers shown on the admin panel's Overview
class AdminStats {
  final int students;
  final int activeWeek; // opened the app in the last 7 days
  final int activeToday; // opened the app in the last 24 hours
  final int posts;
  final int postsWeek;
  final int ratings;
  final int removedUsers;

  const AdminStats({
    this.students = 0,
    this.activeWeek = 0,
    this.activeToday = 0,
    this.posts = 0,
    this.postsWeek = 0,
    this.ratings = 0,
    this.removedUsers = 0,
  });
}

// A student removed by the admin (a document in "bannedUsers")
class RemovedUser {
  final String uid;
  final String anonymousId;
  final String reason;
  final DateTime? removedAt;

  RemovedUser({
    required this.uid,
    required this.anonymousId,
    required this.reason,
    this.removedAt,
  });
}

// Admin-only reads and deletes (firestore.rules allow them only for
// accounts that have a document in "admins").
class AdminRepository {
  static final AdminRepository instance = AdminRepository._();
  AdminRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<int> _count(Query<Map<String, dynamic>> query) async {
    final result = await query.count().get();
    return result.count ?? 0;
  }

  // ---------------- OVERVIEW ----------------

  Future<AdminStats> getStats() async {
    final now = DateTime.now();
    final weekAgo = Timestamp.fromDate(now.subtract(const Duration(days: 7)));
    final dayAgo = Timestamp.fromDate(now.subtract(const Duration(days: 1)));
    final users = _db.collection('users');
    final posts = _db.collection('posts');

    // all counts at the same time
    final counts = await Future.wait([
      _count(users),
      _count(users.where('lastActiveAt', isGreaterThanOrEqualTo: weekAgo)),
      _count(users.where('lastActiveAt', isGreaterThanOrEqualTo: dayAgo)),
      _count(posts),
      _count(posts.where('createdAt', isGreaterThanOrEqualTo: weekAgo)),
      _count(_db.collection('ratings')),
      _count(_db.collection('bannedUsers')),
    ]);
    return AdminStats(
      students: counts[0],
      activeWeek: counts[1],
      activeToday: counts[2],
      posts: counts[3],
      postsWeek: counts[4],
      ratings: counts[5],
      removedUsers: counts[6],
    );
  }

  // ---------------- REMOVING CONTENT ----------------

  // type: 'post', 'comment' or 'review'
  Future<void> removeContent({
    required String type,
    required String targetId,
    String? postId,
  }) async {
    if (type == 'post') {
      await PostRepository.instance.deletePost(targetId);
    } else if (type == 'comment' && postId != null) {
      await _removeComment(postId, targetId);
    } else if (type == 'review') {
      await _db.collection('ratings').doc(targetId).delete();
    }
  }

  // A comment, its replies and their agree / disagree votes
  Future<void> _removeComment(String postId, String commentId) async {
    final post = _db.collection('posts').doc(postId);
    final replies = await post
        .collection('comments')
        .where('parentId', isEqualTo: commentId)
        .get();
    final ids = [commentId, ...replies.docs.map((doc) => doc.id)];
    for (final id in ids) {
      final votes = await post
          .collection('commentVotes')
          .where('commentId', isEqualTo: id)
          .get();
      for (final vote in votes.docs) {
        await vote.reference.delete();
      }
      await post.collection('comments').doc(id).delete();
    }
  }

  // ---------------- REMOVING A STUDENT ----------------

  // Blocks the account (the rules stop all their writes and the app signs
  // them out), then deletes their posts and ratings / reviews.
  Future<void> removeUser({
    required String uid,
    required String anonymousId,
    required String reason,
  }) async {
    await _db.collection('bannedUsers').doc(uid).set({
      'anonymousId': anonymousId,
      'reason': reason,
      'removedAt': FieldValue.serverTimestamp(),
    });

    final posts = await _db
        .collection('posts')
        .where('userId', isEqualTo: uid)
        .get();
    for (final post in posts.docs) {
      await PostRepository.instance.deletePost(post.id);
    }
    final ratings = await _db
        .collection('ratings')
        .where('userId', isEqualTo: uid)
        .get();
    for (final rating in ratings.docs) {
      await rating.reference.delete();
    }
  }

  Future<List<RemovedUser>> getRemovedUsers() async {
    final snapshot = await _db.collection('bannedUsers').get();
    final users = snapshot.docs.map((doc) {
      final data = doc.data();
      final time = data['removedAt'];
      return RemovedUser(
        uid: doc.id,
        anonymousId: data['anonymousId'] as String? ?? 'Unknown',
        reason: data['reason'] as String? ?? '',
        removedAt: time is Timestamp ? time.toDate() : null,
      );
    }).toList();
    users.sort((a, b) {
      final aTime = a.removedAt ?? DateTime.now();
      final bTime = b.removedAt ?? DateTime.now();
      return bTime.compareTo(aTime);
    });
    return users;
  }

  // Lets the student log in and write again (deleted content stays deleted)
  Future<void> restoreUser(String uid) async {
    await _db.collection('bannedUsers').doc(uid).delete();
  }
}
