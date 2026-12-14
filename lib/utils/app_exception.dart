// An error with a simple message that can be shown to the user.
// Services and controllers throw it; views show e.toString() in a SnackBar.
class AppException implements Exception {
  final String message;

  AppException(this.message);

  @override
  String toString() => message;
}

// Thrown when the user logs in before clicking the link in the
// verification email. The Login screen shows a special dialog for it.
class EmailNotVerifiedException extends AppException {
  EmailNotVerifiedException() : super('Please verify your email first');
}
