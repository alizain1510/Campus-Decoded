// Small helpers for lists of rating values (e.g. [4.5, 3.0, 5.0]) and for
// the extra answers (strictness, workload, marks, ...).

import '../models/rating_details_model.dart';

// The average rating, or 0 when there are no ratings
double averageRating(List<double> ratings) {
  if (ratings.isEmpty) return 0;
  return ratings.reduce((a, b) => a + b) / ratings.length;
}

// How many ratings have 5, 4, 3, 2 and 1 stars (index 0 = 5 stars).
// Half ratings are rounded: 4.5 counts as 5 stars, 3.5 as 4 stars.
List<int> countStars(List<double> ratings) {
  final counts = [0, 0, 0, 0, 0];
  for (final rating in ratings) {
    final stars = rating.round().clamp(1, 5);
    counts[5 - stars]++;
  }
  return counts;
}

// "No ratings yet", "1 rating" or "12 ratings"
String ratingsText(int count) {
  if (count == 0) return 'No ratings yet';
  return count == 1 ? '1 rating' : '$count ratings';
}

// ---------------- EXTRA ANSWERS ----------------

// Average of one 1-5 answer (e.g. 'strictness') over the students who
// answered it, or null when nobody did
double? averageLevel(List<RatingDetails> all, String key) {
  final values = [
    for (final details in all)
      if (details.levels[key] != null) details.levels[key]!.toDouble(),
  ];
  if (values.isEmpty) return null;
  return averageRating(values);
}

// The marks range picked most often, e.g. '80-89' (null when nobody
// answered). On a tie the higher range wins.
String? mostCommonMarks(List<RatingDetails> all) {
  String? best;
  int bestCount = 0;
  for (final range in marksRanges) {
    final count = all.where((d) => d.marks == range).length;
    if (count > bestCount) {
      best = range;
      bestCount = count;
    }
  }
  return best;
}

// How many students answered the marks question
int marksAnswerCount(List<RatingDetails> all) {
  return all.where((d) => d.marks != null).length;
}

// Percentage (0-100) of "Yes" answers to "would take again / recommend",
// or null when nobody answered
int? recommendPercent(List<RatingDetails> all) {
  final answers = [
    for (final details in all)
      if (details.recommend != null) details.recommend!,
  ];
  if (answers.isEmpty) return null;
  final yes = answers.where((answer) => answer).length;
  return (yes * 100 / answers.length).round();
}
