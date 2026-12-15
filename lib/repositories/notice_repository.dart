import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notice_model.dart';

// Reads and writes the "notices" collection: messages from the admin to
// one student (warnings, "your post was removed").
class NoticeRepository {
  static final NoticeRepository instance = NoticeRepository._();
  NoticeRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _notices =>
      _db.collection('notices');

  // My notices, newest first
  Future<List<NoticeModel>> getMyNotices(String uid) async {
    final snapshot = await _notices.where('userId', isEqualTo: uid).get();
    return NoticeModel.newestFirst(
      snapshot.docs.map(NoticeModel.fromDoc).toList(),
    );
  }

  Future<int> getUnreadCount(String uid) async {
    final result = await _notices
        .where('userId', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .count()
        .get();
    return result.count ?? 0;
  }

  Future<void> markRead(List<String> noticeIds) async {
    if (noticeIds.isEmpty) return;
    final batch = _db.batch();
    for (final id in noticeIds) {
      batch.update(_notices.doc(id), {'read': true});
    }
    await batch.commit();
  }

  // Admin only (the rules check this)
  Future<void> send({
    required String userId,
    required String type,
    required String message,
    required String contentType,
    required String content,
  }) async {
    await _notices.add({
      'userId': userId,
      'type': type,
      'message': message,
      'contentType': contentType,
      // keep notices short: the first 300 characters are enough
      'content': content.length > 300
          ? '${content.substring(0, 300)}...'
          : content,
      'createdAt': FieldValue.serverTimestamp(),
      'read': false,
    });
  }
}
