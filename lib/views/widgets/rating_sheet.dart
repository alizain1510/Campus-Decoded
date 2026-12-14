import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

// Something that can be rated in the sheet: a teacher, or one teacher's
// section of a course.
class RatingTarget {
  final String id; // teacherId or courseId
  final String title; // e.g. the teacher's name
  final String? subtitle; // e.g. "Theory · BCS · Semester 5"
  final int? myRating; // my current stars, null if not rated yet

  const RatingTarget({
    required this.id,
    required this.title,
    this.subtitle,
    this.myRating,
  });
}

// What the sheet returns: the target and the new stars
// (stars == null means "remove my rating").
class RatingResult {
  final String targetId;
  final int? stars;

  const RatingResult(this.targetId, this.stars);
}

// Bottom sheet to give 1 to 5 stars. With more than one target (a course
// taught by several teachers) the student first picks their teacher.
// It has no text field, so there is no controller to dispose.
class RatingSheet extends StatefulWidget {
  final String title;
  final String? pickLabel; // shown above the targets when there are several
  final List<RatingTarget> targets;

  const RatingSheet({
    super.key,
    required this.title,
    required this.targets,
    this.pickLabel,
  });

  @override
  State<RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends State<RatingSheet> {
  static const _labels = [
    'Tap a star',
    'Poor',
    'Fair',
    'Good',
    'Very good',
    'Excellent',
  ];

  RatingTarget? _target; // null until a teacher is picked (several targets)
  int _stars = 0;

  @override
  void initState() {
    super.initState();
    if (widget.targets.length == 1) _select(widget.targets.first);
  }

  void _select(RatingTarget target) {
    _target = target;
    _stars = target.myRating ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    final hasOld = target?.myRating != null;
    final canSave = target != null && _stars > 0 && _stars != target.myRating;

    return SafeArea(
      child: ConstrainedBox(
        // never taller than 85% of the screen; scrolls if needed
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              if (widget.targets.length > 1) ..._buildTargetList(),
              if (target != null) ...[
                const SizedBox(height: 8),
                _buildStars(),
                Text(
                  _labels[_stars],
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMedium,
                  ),
                ),
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Icon(
                      Icons.visibility_off_outlined,
                      size: 16,
                      color: AppColors.textGrey,
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Your name is never shown with your rating. '
                        'You can change it later.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: canSave
                      ? () => Navigator.pop(
                          context,
                          RatingResult(target.id, _stars),
                        )
                      : null,
                  child: Text(hasOld ? 'Update Rating' : 'Save Rating'),
                ),
                if (hasOld)
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, RatingResult(target.id, null)),
                    child: const Text(
                      'Remove my rating',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // "Which teacher did you take it with?" and one row per teacher
  List<Widget> _buildTargetList() {
    return [
      if (widget.pickLabel != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            widget.pickLabel!,
            style: const TextStyle(fontSize: 13, color: AppColors.textMedium),
          ),
        ),
      for (final target in widget.targets)
        ListTile(
          contentPadding: EdgeInsets.zero,
          onTap: () => setState(() => _select(target)),
          leading: Icon(
            target.id == _target?.id
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: AppColors.primary,
          ),
          title: Text(
            target.title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          subtitle: Text(
            [
              if (target.subtitle != null) target.subtitle!,
              if (target.myRating != null) 'You rated ${target.myRating}★',
            ].join(' · '),
          ),
        ),
    ];
  }

  // Five stars; tapping the 4th star gives 4 stars
  Widget _buildStars() {
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (int i = 1; i <= 5; i++)
          IconButton(
            onPressed: () => setState(() => _stars = i),
            tooltip: '$i ${i == 1 ? 'star' : 'stars'}',
            iconSize: 36,
            icon: Icon(
              i <= _stars ? Icons.star_rounded : Icons.star_border_rounded,
              color: AppColors.accent,
            ),
          ),
      ],
    );
  }
}
