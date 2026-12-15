import 'package:flutter/material.dart';

import '../../controllers/admin_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import '../../repositories/admin_repository.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../../utils/error_text.dart';
import '../../utils/time_utils.dart';
import '../widgets/admin_message_dialog.dart';
import '../widgets/admin_report_card.dart';
import '../widgets/error_retry.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/stat_box.dart';

// Admin Panel (opened when "admin" logs in): Overview numbers, reported
// posts / comments / reviews with Warn / Remove / Remove user / Dismiss,
// and removed students (with Restore). Data is in AdminController.
class AdminPanelScreen extends StatefulWidget {
  final UserModel user; // the admin

  const AdminPanelScreen({super.key, required this.user});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final AdminController _controller = AdminController();
  final AuthController _authController = AuthController();

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _authController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _logout() async {
    try {
      await _authController.logout();
      if (!mounted) return;
      // nothing to go back to after logging out
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (e) {
      _showMessage('Could not log out. ${errorText(e)}');
    }
  }

  // ---------------- ACTIONS ----------------

  String _reasonsOf(ReportGroup group) =>
      group.reasonCounts.keys.join(', ').toLowerCase();

  Future<void> _warn(ReportGroup group) async {
    final message = await showDialog<String>(
      context: context,
      builder: (_) => AdminMessageDialog(
        title: 'Warn ${group.ownerAnonymousId}',
        intro:
            'The student sees this message in their Activity tab. '
            'The ${group.type} stays up.',
        initialMessage:
            'Your ${group.type} was reported for ${_reasonsOf(group)}. '
            'Please follow the community guidelines. Repeated problems can '
            'get your account removed.',
        confirmLabel: 'Send Warning',
      ),
    );
    if (message == null || !mounted) return;
    try {
      await _controller.warn(group, message);
      _showMessage('Warning sent to ${group.ownerAnonymousId}');
    } catch (e) {
      _showMessage('Could not send the warning. ${errorText(e)}');
    }
  }

  Future<void> _remove(ReportGroup group) async {
    final message = await showDialog<String>(
      context: context,
      builder: (_) => AdminMessageDialog(
        title: 'Remove this ${group.type}?',
        intro: group.hasRealAuthor
            ? 'It is deleted for everyone (with its comments and votes). '
                  'The author gets this message in their Activity tab.'
            : 'It is deleted for everyone (with its comments and votes).',
        initialMessage:
            'Your ${group.type} was removed because it was reported for '
            '${_reasonsOf(group)} and breaks the community guidelines.',
        confirmLabel: 'Remove',
        isDanger: true,
      ),
    );
    if (message == null || !mounted) return;
    try {
      await _controller.removeContent(group, message);
      _showMessage('${group.typeLabel} removed');
    } catch (e) {
      _showMessage('Could not remove it. ${errorText(e)}');
    }
  }

  Future<void> _removeUser(ReportGroup group) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${group.ownerAnonymousId}?'),
        content: const Text(
          'The student is signed out and can never log in or write again. '
          'All their posts and reviews are deleted, and this cannot be '
          'undone. (You can let them log in again later from "Removed", '
          'but deleted posts stay deleted.)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Remove user',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _controller.removeUser(group);
      _showMessage('${group.ownerAnonymousId} was removed');
    } catch (e) {
      _showMessage('Could not remove the user. ${errorText(e)}');
    }
  }

  Future<void> _dismiss(ReportGroup group) async {
    try {
      await _controller.dismiss(group);
      _showMessage('Report dismissed');
    } catch (e) {
      _showMessage('Could not dismiss it. ${errorText(e)}');
    }
  }

  Future<void> _restore(RemovedUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Restore ${user.anonymousId}?'),
        content: const Text(
          'They can log in and write again. Their deleted posts and '
          'reviews do not come back.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _controller.restoreUser(user);
      _showMessage('${user.anonymousId} can log in again');
    } catch (e) {
      _showMessage('Could not restore the user. ${errorText(e)}');
    }
  }

  // ---------------- BUILD ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        automaticallyImplyLeading: false, // nothing to go back to
        actions: [
          IconButton(
            onPressed: _controller.retry,
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: _logout,
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.errorMessage != null) {
      return ErrorRetry(
        message: _controller.errorMessage!,
        onRetry: _controller.retry,
      );
    }

    final tab = _controller.tabIndex;
    return RefreshIndicator(
      onRefresh: _controller.load, // pull down to refresh
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SegmentedTabs(
            labels: [
              'Overview',
              'Reports (${_controller.openGroups.length})',
              'Removed (${_controller.removedUsers.length})',
            ],
            selectedIndex: tab,
            onChanged: _controller.selectTab,
          ),
          const SizedBox(height: 16),
          if (tab == 0)
            ..._buildOverview()
          else if (tab == 1)
            ..._buildReports()
          else
            ..._buildRemovedUsers(),
        ],
      ),
    );
  }

  // ---------------- OVERVIEW ----------------

  List<Widget> _buildOverview() {
    final stats = _controller.stats;
    final open = _controller.openGroups.length;
    final percent = stats.students == 0
        ? 0
        : (stats.activeWeek * 100 / stats.students).round();
    final boxes = [
      StatBox(
        label: 'Students',
        icon: Icons.people_outline,
        value: '${stats.students}',
        caption: 'registered',
      ),
      StatBox(
        label: 'Active users',
        icon: Icons.trending_up,
        value: '${stats.activeWeek}',
        caption: 'last 7 days ($percent%)',
      ),
      StatBox(
        label: 'Active today',
        icon: Icons.today_outlined,
        value: '${stats.activeToday}',
        caption: 'last 24 hours',
      ),
      StatBox(
        label: 'Open reports',
        icon: Icons.flag_outlined,
        value: '$open',
        caption: open == 1 ? 'item to review' : 'items to review',
      ),
      StatBox(
        label: 'Posts',
        icon: Icons.article_outlined,
        value: '${stats.posts}',
        caption: '${stats.postsWeek} this week',
      ),
      StatBox(
        label: 'Ratings',
        icon: Icons.star_border,
        value: '${stats.ratings}',
        caption: 'ratings and reviews',
      ),
      StatBox(
        label: 'Removed users',
        icon: Icons.person_off_outlined,
        value: '${stats.removedUsers}',
        caption: 'blocked accounts',
      ),
    ];

    return [
      // two boxes per row; each one is half the width
      LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 8) / 2;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final box in boxes) SizedBox(width: width, child: box),
            ],
          );
        },
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              open == 0
                  ? 'No reports waiting'
                  : '$open reported ${open == 1 ? 'item needs' : 'items need'} '
                        'your review',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Active users are students who opened the app in the last 7 '
              'days (counted from this version on).',
              style: TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
            if (open > 0) ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => _controller.selectTab(1),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Review reports'),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  // ---------------- REPORTS ----------------

  List<Widget> _buildReports() {
    final groups = _controller.shownGroups;
    return [
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: Text('Open (${_controller.openGroups.length})'),
            selected: !_controller.showHandled,
            onSelected: (_) => _controller.setShowHandled(false),
          ),
          ChoiceChip(
            label: Text('Handled (${_controller.handledGroups.length})'),
            selected: _controller.showHandled,
            onSelected: (_) => _controller.setShowHandled(true),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (groups.isEmpty)
        _buildEmpty(
          _controller.showHandled
              ? 'No handled reports yet.'
              : 'No open reports. All clear!',
        )
      else
        for (final group in groups)
          AdminReportCard(
            group: group,
            isBusy: _controller.isBusy(AdminController.keyOf(group)),
            onWarn: () => _warn(group),
            onRemove: () => _remove(group),
            onRemoveUser: () => _removeUser(group),
            onDismiss: () => _dismiss(group),
          ),
    ];
  }

  // ---------------- REMOVED USERS ----------------

  List<Widget> _buildRemovedUsers() {
    final users = _controller.removedUsers;
    if (users.isEmpty) return [_buildEmpty('No removed students.')];
    return [
      for (final user in users)
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: AppTheme.cardDecoration(),
          child: Row(
            children: [
              const Icon(Icons.person_off_outlined, color: AppColors.error),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.anonymousId,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      [
                        if (user.reason.isNotEmpty) user.reason,
                        if (user.removedAt != null) timeAgo(user.removedAt!),
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
              if (_controller.isBusy(user.uid))
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                TextButton(
                  onPressed: () => _restore(user),
                  child: const Text('Restore'),
                ),
            ],
          ),
        ),
    ];
  }

  Widget _buildEmpty(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textGrey),
      ),
    );
  }
}
