import 'package:flutter/material.dart';

import '../../models/rating_details_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import '../../utils/rating_utils.dart';

// "What students say" on the teacher and course profiles: the average of
// each answered question (strictness, workload, ...), the most common marks
// and how many would take again / recommend.
// Shows nothing until at least one student has answered a question.
class RatingFactorsCard extends StatelessWidget {
  final RatingKind kind;
  final List<RatingDetails> details; // every student's answers

  const RatingFactorsCard({
    super.key,
    required this.kind,
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      for (final factor in kind.factors)
        if (averageLevel(details, factor.key) case final average?)
          _LevelRow(
            title: factor.title,
            value:
                '${factor.labelOf(average.round())} · '
                '${average.toStringAsFixed(1)}',
            fraction: average / 5,
          ),
      if (mostCommonMarks(details) case final marks?)
        _LevelRow(
          title: 'Usual marks',
          value: marks,
          caption: _answersText(marksAnswerCount(details)),
        ),
      if (recommendPercent(details) case final percent?)
        _LevelRow(
          title: kind.recommendTitle,
          value: '$percent%',
          fraction: percent / 100,
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.insights_outlined, size: 20, color: AppColors.primary),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'What students say',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Averages of the students who answered each question',
            style: TextStyle(fontSize: 12, color: AppColors.textGrey),
          ),
          ...rows,
        ],
      ),
    );
  }

  static String _answersText(int count) =>
      count == 1 ? 'from 1 answer' : 'most common of $count answers';
}

// One line: title on the left, value on the right, and an optional bar
class _LevelRow extends StatelessWidget {
  final String title;
  final String value;
  final double? fraction; // 0 to 1, for the bar
  final String? caption;

  const _LevelRow({
    required this.title,
    required this.value,
    this.fraction,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wrap: on a narrow screen with big text the value goes below
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMedium,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
          if (fraction != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction!.clamp(0, 1),
                minHeight: 6,
                color: AppColors.accent,
                backgroundColor: AppColors.surfaceContainerHighest,
              ),
            ),
          ],
          if (caption != null)
            Text(
              caption!,
              style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
            ),
        ],
      ),
    );
  }
}
