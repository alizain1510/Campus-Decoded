import 'package:flutter/foundation.dart';

import '../models/notice_model.dart';
import '../models/user_model.dart';
import '../repositories/notice_repository.dart';

// Business logic for the Activity tab: loads the admin's notices for this
// student (warnings, removed content) and marks them as read.
class ActivityController extends ChangeNotifier {
  final UserModel user;

  ActivityController(this.user);

  final NoticeRepository _repository = NoticeRepository.instance;

  List<NoticeModel> notices = [];
  bool isLoading = true;
  String? errorMessage;

  Future<void> load() async {
    errorMessage = null;
    try {
      notices = await _repository.getMyNotices(user.id);
    } catch (e) {
      errorMessage = 'Could not load your activity.';
      debugPrint('Activity load failed: $e');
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

  // The notices that were new when the tab was opened (shown with a dot)
  Set<String> newIds = {};

  // Marks every unread notice as read in Firestore. The "new" dot stays
  // until the next visit, so the student can still see which ones are new.
  Future<void> markAllRead() async {
    final unread = notices.where((n) => !n.read).map((n) => n.id).toList();
    if (unread.isEmpty) return;
    newIds = unread.toSet();
    notifyListeners();
    await _repository.markRead(unread);
  }
}
