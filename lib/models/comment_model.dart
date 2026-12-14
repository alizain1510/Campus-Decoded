import 'package:cloud_firestore/cloud_firestore.dart';

// One comment or reply on a post (posts/{postId}/comments/{commentId}).
// Only the anonymous ID is stored and shown, never the name or email.
class CommentModel {
  final String id;
  final String userId;
  final String anonymousId;
  final String content;
  final DateTime createdAt;

  // null for a comment; for a reply, the id of the comment it belongs to
  final String? parentId;

  CommentModel({
    required this.id,
    required this.userId,
    required this.anonymousId,
    required this.content,
    required this.createdAt,
    this.parentId,
  });

  bool get isReply => parentId != null;

  factory CommentModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final timestamp = data['createdAt'];
    return CommentModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      anonymousId: data['anonymousId'] as String? ?? 'anonymous',
      content: data['content'] as String? ?? '',
      // the server time can be missing for a moment right after sending
      createdAt: timestamp is Timestamp ? timestamp.toDate() : DateTime.now(),
      parentId: data['parentId'] as String?,
    );
  }
}

// A top-level comment with its replies (oldest first).
// comment is null when it was deleted but still has replies:
// the screen then shows "Comment deleted" above the replies.
class CommentThread {
  final String id;
  final CommentModel? comment;
  final List<CommentModel> replies;

  CommentThread({required this.id, this.comment, required this.replies});

  // Puts the flat list of comments into threads (comments oldest first)
  static List<CommentThread> build(List<CommentModel> all) {
    final repliesOf = <String, List<CommentModel>>{};
    for (final reply in all.where((c) => c.isReply)) {
      repliesOf.putIfAbsent(reply.parentId!, () => []).add(reply);
    }

    final threads = <CommentThread>[];
    final topLevelIds = <String>{};
    for (final comment in all.where((c) => !c.isReply)) {
      topLevelIds.add(comment.id);
      threads.add(
        CommentThread(
          id: comment.id,
          comment: comment,
          replies: repliesOf[comment.id] ?? [],
        ),
      );
    }
    // Replies whose comment was deleted
    repliesOf.forEach((parentId, replies) {
      if (!topLevelIds.contains(parentId)) {
        threads.add(CommentThread(id: parentId, replies: replies));
      }
    });

    // Oldest first, by the comment's time (or its first reply's)
    DateTime timeOf(CommentThread t) =>
        t.comment?.createdAt ?? t.replies.first.createdAt;
    threads.sort((a, b) => timeOf(a).compareTo(timeOf(b)));
    return threads;
  }
}
