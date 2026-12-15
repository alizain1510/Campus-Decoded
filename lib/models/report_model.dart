import 'package:cloud_firestore/cloud_firestore.dart';

import 'comment_model.dart';
import 'post_model.dart';
import 'review_model.dart';

// Why something is reported. firestore.rules only accepts these values.
const List<String> reportReasons = [
  'Spam',
  'Harassment or bullying',
  'Hate speech',
  'Inappropriate or offensive',
  'False information',
  'Other',
];

// The post, comment or review a student is reporting.
// ownerId / ownerAnonymousId / content are checked by the rules against the
// real item, so the admin always sees (and acts on) the real author.
class ReportTarget {
  final String type; // 'post', 'comment' or 'review'
  final String targetId; // the post, comment or rating document id
  final String? postId; // the post (for a post or a comment)
  final String ownerId; // uid of the author (never shown to students)
  final String ownerAnonymousId;
  final String content; // the text, so the admin can read it

  const ReportTarget({
    required this.type,
    required this.targetId,
    this.postId,
    required this.ownerId,
    required this.ownerAnonymousId,
    required this.content,
  });

  factory ReportTarget.post(PostModel post) => ReportTarget(
    type: 'post',
    targetId: post.id,
    postId: post.id,
    ownerId: post.userId ?? '',
    ownerAnonymousId: post.anonymousId,
    content: post.content,
  );

  factory ReportTarget.comment(String postId, CommentModel comment) =>
      ReportTarget(
        type: 'comment',
        targetId: comment.id,
        postId: postId,
        ownerId: comment.userId,
        ownerAnonymousId: comment.anonymousId,
        content: comment.content,
      );

  factory ReportTarget.review(ReviewModel review) => ReportTarget(
    type: 'review',
    targetId: review.id,
    ownerId: review.userId,
    ownerAnonymousId: review.anonymousId ?? '',
    content: review.review,
  );
}

// What the admin did with a report
class ReportStatus {
  static const open = 'open';
  static const warned = 'warned';
  static const removed = 'removed'; // the content was removed
  static const userRemoved = 'userRemoved'; // the author was removed
  static const dismissed = 'dismissed';

  static String label(String status) {
    switch (status) {
      case warned:
        return 'Author warned';
      case removed:
        return 'Content removed';
      case userRemoved:
        return 'User removed';
      case dismissed:
        return 'Dismissed';
      default:
        return 'Open';
    }
  }
}

// One student's report (a document in "reports"). Admin only.
class ReportModel {
  final String id; // "<reporter uid>_<targetId>"
  final String reporterId;
  final String type;
  final String targetId;
  final String? postId;
  final String ownerId;
  final String ownerAnonymousId;
  final String content;
  final String reason;
  final String status;
  final DateTime? createdAt;

  ReportModel({
    required this.id,
    required this.reporterId,
    required this.type,
    required this.targetId,
    this.postId,
    required this.ownerId,
    required this.ownerAnonymousId,
    required this.content,
    required this.reason,
    required this.status,
    this.createdAt,
  });

  factory ReportModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final time = data['createdAt'];
    return ReportModel(
      id: doc.id,
      reporterId: data['reporterId'] as String? ?? '',
      type: data['type'] as String? ?? 'post',
      targetId: data['targetId'] as String? ?? '',
      postId: data['postId'] as String?,
      ownerId: data['ownerId'] as String? ?? '',
      ownerAnonymousId: data['ownerAnonymousId'] as String? ?? '',
      content: data['content'] as String? ?? '',
      reason: data['reason'] as String? ?? 'Other',
      status: data['status'] as String? ?? ReportStatus.open,
      createdAt: time is Timestamp ? time.toDate() : null,
    );
  }
}

// All reports about the same post / comment / review, shown as one card
// in the admin panel ("Reported 3 times").
class ReportGroup {
  final List<ReportModel> reports; // newest first, never empty

  ReportGroup(this.reports);

  ReportModel get first => reports.first;
  String get type => first.type;
  String get targetId => first.targetId;
  String? get postId => first.postId;
  String get ownerId => first.ownerId;
  String get ownerAnonymousId => first.ownerAnonymousId;
  String get content => first.content;
  DateTime? get latest => first.createdAt;
  List<String> get reportIds => reports.map((r) => r.id).toList();

  // Open while at least one report has not been handled
  bool get isOpen => reports.any((r) => r.status == ReportStatus.open);

  // What was done (for handled groups)
  String get status => reports
      .map((r) => r.status)
      .firstWhere((s) => s != ReportStatus.open, orElse: () => 'open');

  // The old sample posts have no real author to warn or remove
  bool get hasRealAuthor => ownerId.isNotEmpty && ownerId != 'sample';

  // e.g. {'Spam': 2, 'Hate speech': 1}, most common first
  Map<String, int> get reasonCounts {
    final counts = <String, int>{};
    for (final report in reports) {
      counts[report.reason] = (counts[report.reason] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final entry in sorted) entry.key: entry.value};
  }

  // 'post' -> 'Post'
  String get typeLabel => type[0].toUpperCase() + type.substring(1);

  // Groups reports by the item they are about, newest report first
  static List<ReportGroup> build(List<ReportModel> all) {
    final sorted = [...all]
      ..sort((a, b) {
        final aTime = a.createdAt ?? DateTime.now();
        final bTime = b.createdAt ?? DateTime.now();
        return bTime.compareTo(aTime);
      });
    final byTarget = <String, List<ReportModel>>{};
    for (final report in sorted) {
      byTarget
          .putIfAbsent('${report.type}_${report.targetId}', () => [])
          .add(report);
    }
    return byTarget.values.map(ReportGroup.new).toList();
  }
}
