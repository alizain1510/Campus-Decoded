import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/validators.dart';

// Something that can be rated in the sheet: a teacher, or one teacher's
// section of a course.
class RatingTarget {
  final String id; // teacherId or courseId
  final String title; // e.g. the teacher's name
  final String? subtitle; // e.g. "Theory"
  final int? myRating; // my current stars, null if not rated yet
  final String myReview; // my current review text ('' if none)

  const RatingTarget({
    required this.id,
    required this.title,
    this.subtitle,
    this.myRating,
    this.myReview = '',
  });
}

// What the sheet returns: the target, the new stars and the review text
// (stars == null means "remove my rating and review").
class RatingResult {
  final String targetId;
  final int? stars;
  final String review;

  const RatingResult(this.targetId, this.stars, [this.review = '']);
}

// Bottom sheet to give 1 to 5 stars and an optional written review.
// With more than one target (a course taught by several teachers) the
// student first picks their teacher.
// It owns its TextEditingController and disposes it.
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

  final _formKey = GlobalKey<FormState>();
  final _reviewController = TextEditingController();
  RatingTarget? _target; // null until a teacher is picked (several targets)
  int _stars = 0;

  @override
  void initState() {
    super.initState();
    if (widget.targets.length == 1) _select(widget.targets.first);
    // redraw so "Save" turns on / off while typing
    _reviewController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  void _select(RatingTarget target) {
    _target = target;
    _stars = target.myRating ?? 0;
    _reviewController.text = target.myReview;
  }

  void _save() {
    final target = _target;
    if (target == null) return;
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      RatingResult(target.id, _stars, _reviewController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    final hasOld = target?.myRating != null;
    final changed =
        target != null &&
        (_stars != target.myRating ||
            _reviewController.text.trim() != target.myReview.trim());
    final canSave = target != null && _stars > 0 && changed;

    return Padding(
      // room for the keyboard while typing the review
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: ConstrainedBox(
          // never taller than 85% of the screen; scrolls if needed
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Form(
              key: _formKey,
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
                  if (target != null) ..._buildRatingForm(hasOld, canSave),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildRatingForm(bool hasOld, bool canSave) {
    return [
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
      TextFormField(
        controller: _reviewController,
        minLines: 3,
        maxLines: 6,
        maxLength: Validators.maxReviewLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Write a review (optional)',
          hintText: 'Teaching style, workload, exams, grading...',
          alignLabelWithHint: true,
        ),
        validator: Validators.reviewText,
      ),
      const SizedBox(height: 4),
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
              'Only your anonymous ID is shown with your review. '
              'You can change it later.',
              style: TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      ElevatedButton(
        onPressed: canSave ? _save : null,
        child: Text(hasOld ? 'Update Review' : 'Post Review'),
      ),
      if (hasOld)
        TextButton(
          onPressed: () =>
              Navigator.pop(context, RatingResult(_target!.id, null)),
          child: const Text(
            'Remove my rating and review',
            style: TextStyle(color: AppColors.error),
          ),
        ),
    ];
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
          onTap: () {
            _select(target); // also fills in my old review for this teacher
            setState(() {});
          },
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
