import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../repositories/post_repository.dart';
import '../utils/app_exception.dart';
import '../utils/validators.dart';

// Business logic for the Create Post tab
class CreatePostController extends ChangeNotifier {
  bool isLoading = false;

  // Saves a new post under the user's anonymous ID
  Future<void> publish(UserModel user, String content) async {
    final error = Validators.postContent(content);
    if (error != null) throw AppException(error);

    isLoading = true;
    notifyListeners();
    try {
      await PostRepository.instance.createPost(user, content.trim());
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
