import 'package:cloud_firestore/cloud_firestore.dart';

// Reads and writes Agree / Disagree votes.
//   posts/{postId}/votes/{uid}                       {value}
//   posts/{postId}/commentVotes/{commentId}_{uid}    {commentId, userId, value}
// The document id contains my uid, so I can only have one vote each, and
// the Firestore rules only let me write my own.
// There are no stored counters: the app reads the votes and counts them.
class VoteRepository {
  static final VoteRepository instance = VoteRepository._();
  VoteRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _post(String postId) {
    return _db.collection('posts').doc(postId);
  }

  // ---------------- POST VOTES ----------------

  // uid -> 'agree' / 'disagree'
  Future<Map<String, String>> getPostVotes(String postId) async {
    final snapshot = await _post(postId).collection('votes').get();
    return {
      for (final doc in snapshot.docs) doc.id: doc.data()['value'] as String,
    };
  }

  // value null removes my vote
  Future<void> savePostVote(String postId, String uid, String? value) async {
    final doc = _post(postId).collection('votes').doc(uid);
    if (value == null) {
      await doc.delete();
    } else {
      await doc.set({'value': value});
    }
  }

  // ---------------- COMMENT VOTES ----------------

  // commentId -> (uid -> 'agree' / 'disagree'), for every comment of the post
  Future<Map<String, Map<String, String>>> getCommentVotes(
    String postId,
  ) async {
    final snapshot = await _post(postId).collection('commentVotes').get();
    final result = <String, Map<String, String>>{};
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final commentId = data['commentId'] as String;
      final userId = data['userId'] as String;
      final votesOfComment = result.putIfAbsent(commentId, () => {});
      votesOfComment[userId] = data['value'] as String;
    }
    return result;
  }

  // value null removes my vote
  Future<void> saveCommentVote(
    String postId,
    String commentId,
    String uid,
    String? value,
  ) async {
    final doc = _post(postId)
        .collection('commentVotes')
        .doc('${commentId}_$uid');
    if (value == null) {
      await doc.delete();
    } else {
      await doc.set({'commentId': commentId, 'userId': uid, 'value': value});
    }
  }
}
