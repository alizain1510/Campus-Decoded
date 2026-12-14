// Small helpers for lists of rating values (e.g. [4.5, 3.0, 5.0]).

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
