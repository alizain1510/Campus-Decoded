import 'package:flutter/material.dart';

import '../../models/report_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../../utils/time_utils.dart';

// One reported post / comment / review in the Admin Panel: what it says,
// who wrote it (anonymous ID only), why it was reported and how often,
// and the admin's actions (only while it is still open).
class AdminReportCard extends StatelessWidget {
  final ReportGroup group;
  final bool isBusy; // an action is running
  final VoidCallback onWarn;
  final VoidCallback onRemove;
  final VoidCallback onRemoveUser;
  final VoidCallback onDismiss;

  const AdminReportCard({
    super.key,
    required this.group,
    required this.isBusy,
    required this.onWarn,
    required this.onRemove,
    required this.onRemoveUser,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final count = group.reports.length;
    final time = group.latest;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // [Post] Reported 3 times · 2h ago
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _chip(group.typeLabel, AppColors.primaryFixed, AppColors.primary),
              Text(
                count == 1 ? 'Reported once' : 'Reported $count times',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.error,
                ),
              ),
              if (time != null)
                Text(
                  timeAgo(time),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // Author (anonymous ID only)
          Row(
            children: [
              const Icon(
                Icons.masks_outlined,
                size: 16,
                color: AppColors.textMedium,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  group.hasRealAuthor
                      ? 'By ${group.ownerAnonymousId.isEmpty ? 'a student' : group.ownerAnonymousId}'
                      : 'Sample post (no real author)',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMedium,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // The reported text
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.tagBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              group.content.isEmpty
                  ? '(No text: only stars and answers)'
                  : group.content,
              maxLines: 8,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Reasons, e.g. [Spam ×2] [Hate speech]
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final entry in group.reasonCounts.entries)
                _chip(
                  entry.value == 1 ? entry.key : '${entry.key} ×${entry.value}',
                  AppColors.secondaryFixed,
                  AppColors.onSecondaryFixed,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (isBusy)
            const LinearProgressIndicator()
          else if (group.isOpen)
            _buildActions()
          else
            Align(
              alignment: Alignment.centerLeft,
              child: _chip(
                ReportStatus.label(group.status),
                AppColors.surfaceContainerHigh,
                AppColors.textMedium,
              ),
            ),
        ],
      ),
    );
  }

  // Warn / Remove / Remove user / Dismiss. A sample post has no author
  // to warn or remove.
  Widget _buildActions() {
    final hasAuthor = group.hasRealAuthor;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: hasAuthor ? onWarn : null,
          icon: const Icon(Icons.warning_amber_rounded, size: 18),
          label: const Text('Warn'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.accent),
        ),
        OutlinedButton.icon(
          onPressed: onRemove,
          icon: const Icon(Icons.delete_outline, size: 18),
          label: Text('Remove ${group.type}'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
        ),
        ElevatedButton.icon(
          onPressed: hasAuthor ? onRemoveUser : null,
          icon: const Icon(Icons.person_off_outlined, size: 18),
          label: const Text('Remove user'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 40), // not full width (theme)
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
          ),
        ),
        TextButton(onPressed: onDismiss, child: const Text('Dismiss')),
      ],
    );
  }

  Widget _chip(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
