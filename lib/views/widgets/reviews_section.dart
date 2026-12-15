import 'package:flutter/material.dart';

import '../../models/review_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import 'review_card.dart';

// "Student Reviews" on the teacher and course profiles: a heading with the
// number of reviews, then the review cards (or a message when there are none).
class ReviewsSection extends StatelessWidget {
  final List<ReviewModel> reviews; // only reviews with text, newest first
  final String userId; // to mark my own review with "You"
  final String emptyText;
  final String Function(ReviewModel review)? chipOf; // e.g. the teacher
  // Report a review (only offered on other people's reviews)
  final void Function(ReviewModel review)? onReport;

  const ReviewsSection({
    super.key,
    required this.reviews,
    required this.userId,
    required this.emptyText,
    this.chipOf,
    this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final count = reviews.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              const Icon(
                Icons.forum_outlined,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Student Reviews',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                count == 1 ? '1 review' : '$count reviews',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
        if (reviews.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration(),
            child: Row(
              children: [
                const Icon(
                  Icons.rate_review_outlined,
                  color: AppColors.outline,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    emptyText,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMedium,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          for (final review in reviews)
            ReviewCard(
              review: review,
              isMine: review.userId == userId,
              chipLabel: chipOf?.call(review),
              onReport: onReport == null || review.userId == userId
                  ? null
                  : () => onReport!(review),
            ),
      ],
    );
  }
}
