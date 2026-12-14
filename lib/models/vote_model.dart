// Agree / Disagree counts for one post or comment, and my own vote.
// Votes are saved as one document per user with value 'agree' or 'disagree'
// (posts/{postId}/votes/{uid} and posts/{postId}/commentVotes/{commentId}_{uid}).
class VoteSummary {
  static const String agree = 'agree';
  static const String disagree = 'disagree';

  final int agreeCount;
  final int disagreeCount;
  final String? myVote; // 'agree', 'disagree' or null (not voted)

  const VoteSummary({this.agreeCount = 0, this.disagreeCount = 0, this.myVote});

  // Counts the votes. valueByUser: uid -> 'agree' / 'disagree'
  factory VoteSummary.fromVotes(Map<String, String> valueByUser, String myUid) {
    final values = valueByUser.values;
    return VoteSummary(
      agreeCount: values.where((v) => v == agree).length,
      disagreeCount: values.where((v) => v == disagree).length,
      myVote: valueByUser[myUid],
    );
  }

  // The counts after I tap a button: tapping my current vote again
  // removes it, tapping the other button switches it.
  VoteSummary tap(String value) {
    int agrees = agreeCount;
    int disagrees = disagreeCount;
    // take my old vote away...
    if (myVote == agree) agrees--;
    if (myVote == disagree) disagrees--;
    // ...and add the new one (none if I tapped the same button again)
    final newVote = myVote == value ? null : value;
    if (newVote == agree) agrees++;
    if (newVote == disagree) disagrees++;
    return VoteSummary(
      agreeCount: agrees,
      disagreeCount: disagrees,
      myVote: newVote,
    );
  }
}
