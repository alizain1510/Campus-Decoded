import 'package:flutter/material.dart';

import '../../models/review_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../../utils/time_utils.dart';

// One written review (Stitch design "Student Testimonials"): masked avatar,
// anonymous ID, time, an optional chip (e.g. the teacher on a course page),
// the stars and the text. Never shows a name or email.
class ReviewCard extends StatelessWidget {
  final ReviewModel review;
  final bool isMine;
  final String? chipLabel;
  final VoidCallback? onReport; // other people's reviews only

  const ReviewCard({
    super.key,
    required this.review,
    this.isMine = false,
    this.chipLabel,
    this.onReport,
  });

  @override
  Widget build(BuildContext context) {
    final time = review.updatedAt;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.masks_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          review.anonymousId ?? 'Anonymous student',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (isMine)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainer,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'You',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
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
                  ],
                ),
              ),
              if (chipLabel != null && chipLabel!.isNotEmpty) ...[
                const SizedBox(width: 8),
                // Flexible: a long teacher name is cut with "…"
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      chipLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ],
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
          const SizedBox(height: 10),
          // ★★★★☆ (screen readers: "4 out of 5 stars")
          Semantics(
            label: '${review.stars} out of 5 stars',
            excludeSemantics: true,
            child: Row(
              children: [
                for (int i = 1; i <= 5; i++)
                  Icon(
                    i <= review.stars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 18,
                    color: AppColors.accent,
                  ),
              ],
            ),
          ),
          if (!review.details.isEmpty) ...[
            const SizedBox(height: 8),
            _buildAnswerChips(),
          ],
          if (review.hasText) ...[
            const SizedBox(height: 6),
            Text(
              review.review,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.textDark,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // e.g. [Strictness: Strict] [Workload: Heavy] [Marks: 80-89]
  Widget _buildAnswerChips() {
    final details = review.details;
    final kind = review.kind;
    final texts = [
      for (final factor in kind.factors)
        if (details.levels[factor.key] case final level?)
          '${factor.title}: ${factor.labelOf(level)}',
      if (details.marks != null) 'Marks: ${details.marks}',
      if (details.recommend != null) kind.recommendChip(details.recommend!),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final text in texts)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.tagBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMedium,
              ),
            ),
          ),
      ],
    );
  }
}
