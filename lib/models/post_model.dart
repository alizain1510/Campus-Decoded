import 'package:cloud_firestore/cloud_firestore.dart';

import 'post_tag_model.dart';

class PostModel {
  final String id;
  final String? userId; // 'sample' for the dummy posts
  final String anonymousId; // only the anonymous ID is ever shown publicly
  final String content;
  final String createdAt; // ISO text, so PostCard stays the same
  final PostTagModel tag; // the teacher / course this post is about

  PostModel({
    required this.id,
    required this.userId,
    required this.anonymousId,
    required this.content,
    required this.createdAt,
    this.tag = const PostTagModel(),
  });

  factory PostModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final timestamp = data['createdAt'];
    final date = timestamp is Timestamp ? timestamp.toDate() : DateTime.now();

    return PostModel(
      id: doc.id,
      userId: data['userId'],
      anonymousId: data['anonymousId'] ?? 'anonymous',
      content: data['content'] ?? '',
      createdAt: date.toIso8601String(),
      tag: PostTagModel.fromMap(data),
    );
  }
}
