// All form rules in one place. Each method returns an error message,
// or null when the value is OK (this is what TextFormField expects).
class Validators {
  // Only university student emails can register
  static const String universityDomain = '@students.cuisahiwal.edu.pk';

  // true for emails like fa22-bcs-001@students.cuisahiwal.edu.pk
  static bool isUniversityEmail(String email) {
    final value = email.trim().toLowerCase();
    return value.endsWith(universityDomain) &&
        value.length > universityDomain.length; // something before the @
  }

  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your name';
    }
    return null;
  }

  // Login: any email format
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    if (!value.contains('@') || !value.contains('.')) {
      return 'Enter a valid email';
    }
    return null;
  }

  // Sign up and forgot password: university email only
  static String? universityEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    if (!isUniversityEmail(value)) {
      return 'Use your $universityDomain email';
    }
    return null;
  }

  // Login: just must not be empty
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    return null;
  }

  // Sign up: at least 6 characters (Firebase's minimum)
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter a password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  // Create and edit post: at least 5 characters
  static String? postContent(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Write something before publishing';
    }
    if (value.trim().length < 5) {
      return 'Post is too short';
    }
    return null;
  }

  // Written review (optional): empty is fine (stars only); otherwise at
  // least 5 characters and at most 1000 (the same limit is in the rules)
  static const int maxReviewLength = 1000;

  static String? reviewText(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    if (text.length < 5) return 'Review is too short';
    if (text.length > maxReviewLength) {
      return 'Review is too long (max $maxReviewLength characters)';
    }
    return null;
  }

  // Comments and replies: not empty, at most 1000 characters
  // (the same limit is in the Firestore rules)
  static const int maxCommentLength = 1000;

  static String? commentContent(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Write a comment first';
    }
    if (value.trim().length > maxCommentLength) {
      return 'Comment is too long (max $maxCommentLength characters)';
    }
    return null;
  }
}
