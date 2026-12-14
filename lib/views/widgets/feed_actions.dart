import 'package:flutter/material.dart';

import '../../models/vote_model.dart';
import '../../utils/app_colors.dart';

// The row under each post in the Home feed (Stitch design):
// [👍 24 | 👎 3]  [💬 18]
// 👍 = Agree, 👎 = Disagree. My vote is highlighted: Agree in terracotta,
// Disagree in green, on a white background. Tapping the comment chip opens
// the post's discussion.
class FeedActions extends StatelessWidget {
  final VoteSummary votes;
  final void Function(String value) onVote; // VoteSummary.agree / .disagree
  final bool enabled; // false while my vote is being saved
  final int? commentCount; // null if not loaded
  final VoidCallback onComments;

  const FeedActions({
    super.key,
    required this.votes,
    required this.onVote,
    required this.onComments,
    this.commentCount,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    // Wrap: on a very narrow screen or with big text the comment chip
    // moves to the next line instead of overflowing
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _voteButton(
                value: VoteSummary.agree,
                icon: Icons.thumb_up_outlined,
                activeIcon: Icons.thumb_up,
                count: votes.agreeCount,
                activeColor: AppColors.secondary,
              ),
              Container(width: 1, height: 14, color: AppColors.border),
              _voteButton(
                value: VoteSummary.disagree,
                icon: Icons.thumb_down_outlined,
                activeIcon: Icons.thumb_down,
                count: votes.disagreeCount,
                activeColor: AppColors.primary,
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: commentCount == null
              ? 'Open comments'
              : '$commentCount comments, open',
          excludeSemantics: true,
          child: Material(
            color: AppColors.surfaceContainer,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onComments,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline,
                      size: 16,
                      color: AppColors.textMedium,
                    ),
                    if (commentCount != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '$commentCount',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMedium,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _voteButton({
    required String value,
    required IconData icon,
    required IconData activeIcon,
    required int count,
    required Color activeColor,
  }) {
    final isActive = votes.myVote == value;
    final color = isActive ? activeColor : AppColors.textMedium;
    final label = value == VoteSummary.agree ? 'Agree' : 'Disagree';

    // Screen readers say e.g. "Agree, 24 votes, selected"
    return Semantics(
      button: true,
      selected: isActive,
      label: '$label, $count ${count == 1 ? 'vote' : 'votes'}',
      excludeSemantics: true,
      child: Material(
        color: isActive ? AppColors.white : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? () => onVote(value) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isActive ? activeIcon : icon, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
