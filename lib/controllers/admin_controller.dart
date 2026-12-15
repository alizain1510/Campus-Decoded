import 'package:flutter/foundation.dart';

import '../models/notice_model.dart';
import '../models/report_model.dart';
import '../repositories/admin_repository.dart';
import '../repositories/notice_repository.dart';
import '../repositories/report_repository.dart';

// Business logic for the Admin Panel: the numbers on Overview, the reported
// posts / comments / reviews and what the admin does with them (warn,
// remove content, remove the student, dismiss), and removed students.
class AdminController extends ChangeNotifier {
  final AdminRepository _admin = AdminRepository.instance;
  final ReportRepository _reports = ReportRepository.instance;
  final NoticeRepository _notices = NoticeRepository.instance;

  AdminStats stats = const AdminStats();
  List<ReportGroup> groups = []; // every reported item, newest first
  List<RemovedUser> removedUsers = [];
  bool isLoading = true;
  String? errorMessage;

  Future<void> load() async {
    errorMessage = null;
    try {
      final results = await Future.wait([
        _admin.getStats(),
        _reports.getAllReports(),
        _admin.getRemovedUsers(),
      ]);
      stats = results[0] as AdminStats;
      groups = ReportGroup.build(results[1] as List<ReportModel>);
      removedUsers = results[2] as List<RemovedUser>;
    } catch (e) {
      errorMessage = 'Could not load the admin panel.';
      debugPrint('Admin load failed: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    isLoading = true;
    notifyListeners();
    await load();
  }

  // ---------------- TABS ----------------

  int tabIndex = 0; // 0 Overview, 1 Reports, 2 Removed users
  bool showHandled = false; // Reports: open ones, or already handled

  void selectTab(int index) {
    tabIndex = index;
    notifyListeners();
  }

  void setShowHandled(bool value) {
    showHandled = value;
    notifyListeners();
  }

  List<ReportGroup> get openGroups => groups.where((g) => g.isOpen).toList();
  List<ReportGroup> get handledGroups =>
      groups.where((g) => !g.isOpen).toList();
  List<ReportGroup> get shownGroups => showHandled ? handledGroups : openGroups;

  // ---------------- ACTIONS ----------------

  final Set<String> _busy = {}; // groups / students being worked on

  bool isBusy(String key) => _busy.contains(key);

  static String keyOf(ReportGroup group) => '${group.type}_${group.targetId}';

  Future<void> _run(String key, Future<void> Function() action) async {
    _busy.add(key);
    notifyListeners();
    try {
      await action();
      await load(); // fresh numbers and lists
    } finally {
      _busy.remove(key);
      notifyListeners();
    }
  }

  // Sends the author a warning (shown in their Activity tab)
  Future<void> warn(ReportGroup group, String message) {
    return _run(keyOf(group), () async {
      await _notices.send(
        userId: group.ownerId,
        type: NoticeModel.warning,
        message: message,
        contentType: group.type,
        content: group.content,
      );
      await _reports.setStatus(group.reportIds, ReportStatus.warned);
    });
  }

  // Deletes the post / comment / review and tells the author why
  Future<void> removeContent(ReportGroup group, String message) {
    return _run(keyOf(group), () async {
      await _admin.removeContent(
        type: group.type,
        targetId: group.targetId,
        postId: group.postId,
      );
      if (group.hasRealAuthor) {
        await _notices.send(
          userId: group.ownerId,
          type: NoticeModel.removed,
          message: message,
          contentType: group.type,
          content: group.content,
        );
      }
      await _reports.setStatus(group.reportIds, ReportStatus.removed);
    });
  }

  // Blocks the author for good and deletes their posts and reviews.
  // Every open report about them is closed too.
  Future<void> removeUser(ReportGroup group) {
    return _run(keyOf(group), () async {
      final reasons = group.reasonCounts.keys.join(', ');
      await _admin.removeUser(
        uid: group.ownerId,
        anonymousId: group.ownerAnonymousId,
        reason: reasons,
      );
      // the reported comment is not one of their posts, so remove it too
      if (group.type == 'comment') {
        await _admin.removeContent(
          type: group.type,
          targetId: group.targetId,
          postId: group.postId,
        );
      }
      final open = await _reports.getOpenReportIdsAbout(group.ownerId);
      await _reports.setStatus(
        {...open, ...group.reportIds}.toList(),
        ReportStatus.userRemoved,
      );
    });
  }

  // Nothing wrong: closes the reports without doing anything
  Future<void> dismiss(ReportGroup group) {
    return _run(keyOf(group), () async {
      await _reports.setStatus(group.reportIds, ReportStatus.dismissed);
    });
  }

  // Lets a removed student log in again
  Future<void> restoreUser(RemovedUser user) {
    return _run(user.uid, () => _admin.restoreUser(user.uid));
  }
}
