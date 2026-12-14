import 'package:flutter/foundation.dart';

import '../repositories/post_repository.dart';
import '../services/auth_service.dart';

// Business logic for the Profile tab
class ProfileController extends ChangeNotifier {
  int postCount = 0;

  // How many posts this user has written
  Future<void> loadPostCount(String userId) async {
    postCount = await PostRepository.instance.getPostCountByUser(userId);
    notifyListeners();
  }

  Future<void> logout() async {
    await AuthService.instance.signOut();
  }
}
