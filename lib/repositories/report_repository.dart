import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/report_model.dart';

// Reads and writes the "reports" collection.
// The document id is "<reporter uid>_<targetId>", so a student can report
// each post / comment / review only once.
class ReportRepository {
  static final ReportRepository instance = ReportRepository._();
  ReportRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _reports =>
      _db.collection('reports');

  // ---------------- STUDENTS ----------------

  Future<bool> hasReported(String uid, String targetId) async {
    final doc = await _reports.doc('${uid}_$targetId').get();
    return doc.exists;
  }

  Future<void> report(String uid, ReportTarget target, String reason) async {
    await _reports.doc('${uid}_${target.targetId}').set({
      'reporterId': uid,
      'type': target.type,
      'targetId': target.targetId,
      if (target.postId != null) 'postId': target.postId,
      'ownerId': target.ownerId,
      'ownerAnonymousId': target.ownerAnonymousId,
      'content': target.content,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(), // the rules check this
      'status': ReportStatus.open,
    });
  }

  // ---------------- ADMIN ----------------

  // The latest 500 reports (open and handled)
  Future<List<ReportModel>> getAllReports() async {
    final snapshot = await _reports
        .orderBy('createdAt', descending: true)
        .limit(500)
        .get();
    return snapshot.docs.map(ReportModel.fromDoc).toList();
  }

  // Every still-open report about one student's content
  Future<List<String>> getOpenReportIdsAbout(String ownerId) async {
    final snapshot = await _reports.where('ownerId', isEqualTo: ownerId).get();
    return snapshot.docs
        .where((doc) => doc.data()['status'] == ReportStatus.open)
        .map((doc) => doc.id)
        .toList();
  }

  Future<void> setStatus(List<String> reportIds, String status) async {
    final batch = _db.batch();
    for (final id in reportIds) {
      batch.update(_reports.doc(id), {'status': status});
    }
    await batch.commit();
  }
}
