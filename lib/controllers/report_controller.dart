import '../models/report_model.dart';
import '../models/user_model.dart';
import '../repositories/report_repository.dart';
import '../utils/app_exception.dart';

// Sends a student's report of a post, comment or review to the admin.
// Used by the report sheet on every screen that shows other people's
// posts, comments or reviews.
class ReportController {
  final ReportRepository _repository = ReportRepository.instance;

  // Throws an AppException with a friendly message when it is not allowed
  Future<void> report(
    UserModel user,
    ReportTarget target,
    String reason,
  ) async {
    if (target.ownerId == user.id) {
      throw AppException('You cannot report your own ${target.type}.');
    }
    if (await _repository.hasReported(user.id, target.targetId)) {
      throw AppException(
        'You already reported this ${target.type}. The admin will review it.',
      );
    }
    await _repository.report(user.id, target, reason);
  }
}
