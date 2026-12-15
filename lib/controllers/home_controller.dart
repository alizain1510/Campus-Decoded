import 'package:flutter/foundation.dart';

import '../models/post_model.dart';
import '../models/user_model.dart';
import '../models/vote_model.dart';
import '../repositories/comment_repository.dart';
import '../repositories/notice_repository.dart';
import '../repositories/post_repository.dart';
import '../repositories/seed_repository.dart';
import '../repositories/user_repository.dart';
import '../repositories/vote_repository.dart';
import '../services/notification_service.dart';
import '../utils/app_exception.dart';

// Business logic for the Home feed: loading posts, the filter chips,
// and editing / deleting the user's own posts.
class HomeController extends ChangeNotifier {
  final UserModel user; // the logged-in user

  HomeController(this.user);

  final PostRepository _postRepository = PostRepository.instance;

  // Filter chips: 0 For You (all), 1 Recent (last 24 h), 2 My Posts
  static const List<String> filters = ['For You', 'Recent', 'My Posts'];

  List<PostModel> posts = [];
  bool isLoading = true;
  int filterIndex = 0;

  // Runs once when Home opens
  Future<void> setup() async {
    await SeedRepository.instance.seedIfNeeded(); // uploads sample data once
    await loadPosts();
    // Adds the real teachers and courses from the CSV (only the first time)
    await SeedRepository.instance.importCsvIfNeeded();
  }

  // Turns on push notifications and saves this phone's ID in the profile
  Future<void> setupNotifications() async {
    await NotificationService.instance.init(
      onRegistered: (fid) {
        debugPrint('FCM ID: $fid');
        UserRepository.instance
            .saveFcmId(user.id, fid)
            .catchError((e) => debugPrint('Could not save FCM ID: $e'));
      },
    );
  }

  // Notification text ("title\nbody") that arrives while the app is open
  Stream<String> get notificationTexts {
    return NotificationService.instance.foregroundMessages
        .where((message) => message.notification != null)
        .map((message) {
          final title = message.notification!.title ?? '';
          final body = message.notification!.body ?? '';
          return title.isEmpty ? body : '$title\n$body';
        });
  }

  // Reads all posts from Firestore
  Future<void> loadPosts() async {
    try {
      posts = await _postRepository.getPosts();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void selectFilter(int index) {
    filterIndex = index;
    notifyListeners();
  }

  // The posts for the selected chip
  List<PostModel> get filteredPosts {
    if (filterIndex == 1) {
      // posts from the last 24 hours
      return posts.where((p) {
        final age = DateTime.now().difference(DateTime.parse(p.createdAt));
        return age.inHours < 24;
      }).toList();
    }
    if (filterIndex == 2) {
      // only my posts
      return posts.where((p) => p.userId == user.id).toList();
    }
    return posts;
  }

  // Edit / Delete only appear on (and only work for) the user's own posts
  // How many admin messages (Activity tab) I have not seen yet
  Future<int> getUnreadNoticeCount() {
    return NoticeRepository.instance.getUnreadCount(user.id);
  }

  bool isMine(PostModel post) => post.userId == user.id;

  Future<void> updatePost(PostModel post, String newContent) async {
    if (!isMine(post)) throw AppException('You can only edit your own posts');
    await _postRepository.updatePost(post.id, newContent.trim());
    await loadPosts();
  }

  Future<void> deletePost(PostModel post) async {
    if (!isMine(post)) throw AppException('You can only delete your own posts');
    await _postRepository.deletePost(post.id);
    await loadPosts();
  }

  // ---------------- AGREE / DISAGREE & COMMENT COUNTS ----------------

  Map<String, VoteSummary> _postVotes = {}; // postId -> votes
  Map<String, int> _commentCounts = {}; // postId -> number of comments
  final Set<String> _savingVotes = {}; // posts whose vote is being saved

  // null until loaded (the card then shows no vote buttons yet)
  VoteSummary? votesOf(PostModel post) => _postVotes[post.id];
  int? commentCountOf(PostModel post) => _commentCounts[post.id];
  bool isSavingVote(PostModel post) => _savingVotes.contains(post.id);

  // Reads the votes and the comment count of every post in the feed,
  // all at the same time. Throws if Firestore refuses or is unreachable.
  Future<void> loadVotesAndCounts() async {
    final ids = posts.map((p) => p.id).toList();
    final votes = await Future.wait(
      ids.map(VoteRepository.instance.getPostVotes),
    );
    final counts = await Future.wait(
      ids.map(CommentRepository.instance.getCommentCount),
    );
    _postVotes = {
      for (int i = 0; i < ids.length; i++)
        ids[i]: VoteSummary.fromVotes(votes[i], user.id),
    };
    _commentCounts = {for (int i = 0; i < ids.length; i++) ids[i]: counts[i]};
    notifyListeners();
  }

  // value: VoteSummary.agree or VoteSummary.disagree. Tapping my vote
  // again removes it. The count changes at once and goes back on error.
  Future<void> votePost(PostModel post, String value) async {
    if (isSavingVote(post)) return; // ignore double taps
    final before = votesOf(post) ?? const VoteSummary();
    final after = before.tap(value);
    _postVotes[post.id] = after;
    _savingVotes.add(post.id);
    notifyListeners();
    try {
      await VoteRepository.instance.savePostVote(
        post.id,
        user.id,
        after.myVote,
      );
    } catch (e) {
      _postVotes[post.id] = before;
      rethrow;
    } finally {
      _savingVotes.remove(post.id);
      notifyListeners();
    }
  }
}
