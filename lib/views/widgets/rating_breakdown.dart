import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

// "Evaluation Breakdown": one bar per star level (5★ to 1★) showing
// what percentage of ratings gave that many stars.
class RatingBreakdown extends StatelessWidget {
  final List<int> starCounts; // index 0 = 5 stars ... index 4 = 1 star

  const RatingBreakdown({super.key, required this.starCounts});

  @override
  Widget build(BuildContext context) {
    final total = starCounts.fold(0, (a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Evaluation Breakdown',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          if (total == 0)
            const Text(
              'No ratings yet.',
              style: TextStyle(fontSize: 13, color: AppColors.textMedium),
            )
          else
            for (int i = 0; i < 5; i++)
              _barRow(stars: 5 - i, fraction: starCounts[i] / total),
        ],
      ),
    );
  }

  Widget _barRow({required int stars, required double fraction}) {
    // Green for good ratings, grey for 3 stars, peach for low ratings
    final Color barColor;
    if (stars == 5) {
      barColor = AppColors.primaryDark;
    } else if (stars == 4) {
      barColor = AppColors.primary;
    } else if (stars == 3) {
      barColor = AppColors.outline;
    } else {
      barColor = AppColors.secondaryFixedDim;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$stars★',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textMedium,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
                color: barColor,
                backgroundColor: AppColors.surfaceContainerHighest,
              ),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              '${(fraction * 100).round()}%',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
