import 'package:flutter/material.dart';

import '../../controllers/activity_controller.dart';
import '../../models/notice_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../../utils/error_text.dart';
import '../../utils/time_utils.dart';
import '../widgets/error_retry.dart';

// Activity tab: messages from the admin (warnings, removed posts /
// comments / reviews), newest first. Opening the tab marks them as read.
class ActivityScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback? onSeen; // e.g. clears the badge on the bottom bar

  const ActivityScreen({super.key, required this.user, this.onSeen});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  late final ActivityController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ActivityController(widget.user);
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _controller.load();
    try {
      await _controller.markAllRead();
      widget.onSeen?.call();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update activity. ${errorText(e)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_controller.errorMessage != null) {
          return ErrorRetry(
            message: _controller.errorMessage!,
            onRetry: _controller.retry,
          );
        }
        return RefreshIndicator(
          onRefresh: _load, // pull down to refresh
          child: _controller.notices.isEmpty
              ? _buildEmpty()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const Text(
                      'Messages from the admin',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final notice in _controller.notices)
                      _NoticeCard(
                        notice: notice,
                        isNew: _controller.newIds.contains(notice.id),
                      ),
                  ],
                ),
        );
      },
    );
  }

  // A ListView so pull to refresh still works when it is empty
  Widget _buildEmpty() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 80),
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none,
              size: 30,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'No recent activity',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Messages from the admin will appear here.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.textGrey),
        ),
      ],
    );
  }
}

// One warning / removal message
class _NoticeCard extends StatelessWidget {
  final NoticeModel notice;
  final bool isNew;

  const _NoticeCard({required this.notice, required this.isNew});

  @override
  Widget build(BuildContext context) {
    final color = notice.isWarning ? AppColors.accent : AppColors.error;
    final time = notice.createdAt;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: notice.isWarning
                  ? AppColors.secondaryFixed
                  : AppColors.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: Icon(
              notice.isWarning
                  ? Icons.warning_amber_rounded
                  : Icons.delete_outline,
              size: 20,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      notice.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    if (isNew)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'New',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
                if (time != null)
                  Text(
                    timeAgo(time),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textGrey,
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  notice.message,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.textDark,
                  ),
                ),
                if (notice.content.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.tagBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      'Your ${notice.contentType}: "${notice.content}"',
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textMedium,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
