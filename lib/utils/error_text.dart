import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'app_exception.dart';

// Turns an error into a short message for a SnackBar.
// Firestore errors look like "[cloud_firestore/permission-denied] ..."; the
// common ones get a clear explanation instead.
String errorText(Object error) {
  if (error is AppException) return error.message;
  if (error is FirebaseException) {
    debugPrint('Firebase error: ${error.code} ${error.message}');
    switch (error.code) {
      case 'permission-denied':
        // Usually means the latest firestore.rules are not published yet
        return 'Not allowed by the database rules (permission denied).';
      case 'unavailable':
        return 'No internet connection. Please try again.';
      case 'not-found':
        return 'This was deleted.';
    }
    return error.message ?? error.code;
  }
  return error.toString();
}
