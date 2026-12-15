import 'package:flutter/material.dart';

import '../../models/comment_model.dart';
import '../../models/vote_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/time_utils.dart';
import 'vote_bar.dart';

// One comment (white card) or reply (smaller, light green card).
// Shows only the anonymous ID, plus an "OP" badge when the post's writer
// commented, and "You" on my own comments (which can be deleted).
class CommentTile extends StatelessWidget {
  final CommentModel comment;
  final bool isMine;
  final bool isPostAuthor;
  final VoidCallback onReply;
  final VoidCallback? onDelete; // only for my own comments
  final VoidCallback? onReport; // only for other people's comments
  final VoteSummary votes;
  final void Function(String value) onVote;
  final bool isSavingVote;

  const CommentTile({
    super.key,
    required this.comment,
    required this.isMine,
    required this.isPostAuthor,
    required this.onReply,
    this.onDelete,
    this.onReport,
    required this.votes,
    required this.onVote,
    this.isSavingVote = false,
  });

  @override
  Widget build(BuildContext context) {
    final isReply = comment.isReply;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.all(isReply ? 10 : 14),
      decoration: BoxDecoration(
        color: isReply ? AppColors.surfaceContainerLow : AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isReply
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0A202923),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(isReply),
          const SizedBox(height: 8),
          Text(
            comment.content,
            style: TextStyle(
              fontSize: isReply ? 14 : 15,
              height: 1.45,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              // Wrap: with big text or a narrow screen, Reply moves
              // under the vote buttons instead of overflowing
              Expanded(
                child: Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    VoteBar(
                      votes: votes,
                      onVote: onVote,
                      small: true,
                      enabled: !isSavingVote,
                    ),
                    TextButton.icon(
                      onPressed: onReply,
                      icon: const Icon(Icons.reply, size: 16),
                      label: const Text('Reply'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                        textStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Delete',
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 18,
                    color: AppColors.textGrey,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              if (onReport != null)
                IconButton(
                  onPressed: onReport,
                  tooltip: 'Report',
                  icon: const Icon(
                    Icons.flag_outlined,
                    size: 18,
                    color: AppColors.textGrey,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }

  // Avatar, anonymous ID, badges and time
  Widget _buildHeader(bool isReply) {
    final avatarSize = isReply ? 24.0 : 32.0;
    return Row(
      children: [
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: BoxDecoration(
            color: isReply ? AppColors.primaryFixed : AppColors.secondaryFixed,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.school_outlined,
            size: isReply ? 14 : 18,
            color: isReply ? AppColors.primary : AppColors.secondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                comment.anonymousId,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              if (isPostAuthor) _badge('OP', AppColors.primary, Colors.white),
              if (isMine)
                _badge('You', AppColors.surfaceContainer, AppColors.primary),
              Text(
                timeAgo(comment.createdAt),
                style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _badge(String text, Color background, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
