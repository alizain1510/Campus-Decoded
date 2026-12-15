import 'package:cloud_firestore/cloud_firestore.dart';

// A message from the admin to one student (a document in "notices"),
// shown in the student's Activity tab: a warning, or "your post was removed".
class NoticeModel {
  static const warning = 'warning';
  static const removed = 'removed';

  final String id;
  final String userId; // the student it is for
  final String type; // warning or removed
  final String message; // written by the admin
  final String contentType; // 'post', 'comment' or 'review'
  final String content; // the reported text (may be empty)
  final DateTime? createdAt;
  final bool read;

  NoticeModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.message,
    this.contentType = 'post',
    this.content = '',
    this.createdAt,
    this.read = false,
  });

  bool get isWarning => type == warning;

  // "Warning from the admin" / "Your post was removed"
  String get title =>
      isWarning ? 'Warning from the admin' : 'Your $contentType was removed';

  factory NoticeModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final time = data['createdAt'];
    return NoticeModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      type: data['type'] as String? ?? warning,
      message: data['message'] as String? ?? '',
      contentType: data['contentType'] as String? ?? 'post',
      content: data['content'] as String? ?? '',
      createdAt: time is Timestamp ? time.toDate() : null,
      read: data['read'] as bool? ?? false,
    );
  }

  // Newest first (a notice saved a moment ago may not have its time yet)
  static List<NoticeModel> newestFirst(List<NoticeModel> all) {
    return [...all]..sort((a, b) {
      final aTime = a.createdAt ?? DateTime.now();
      final bTime = b.createdAt ?? DateTime.now();
      return bTime.compareTo(aTime);
    });
  }
}
