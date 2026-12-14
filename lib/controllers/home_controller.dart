import 'package:flutter/foundation.dart';

import '../models/post_model.dart';
import '../models/user_model.dart';
import '../repositories/post_repository.dart';
import '../repositories/seed_repository.dart';
import '../repositories/user_repository.dart';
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
}
