import 'package:firebase_auth/firebase_auth.dart';

import '../utils/app_exception.dart';

// Talks to Firebase Authentication. It only wraps Firebase calls and turns
// Firebase errors into simple messages. The rules (who may log in, what
// happens after sign up) are in AuthController.
class AuthService {
  static final AuthService instance = AuthService._();
  AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  // The user saved on this phone, or null if nobody is logged in
  User? get currentUser => _auth.currentUser;

  // Creates the account and saves the user's name on it
  Future<User> createAccount(
    String fullName,
    String email,
    String password,
  ) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await cred.user!.updateDisplayName(fullName);
      return cred.user!;
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e.code));
    }
  }

  Future<User> signIn(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return cred.user!;
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e.code));
    }
  }

  // Sends the "verify your email" link to the user
  Future<void> sendVerificationEmail(User user) async {
    try {
      await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e.code));
    }
  }

  // Asks Firebase for the latest "email verified" status of the saved user.
  // If there is no internet we just keep the saved status.
  Future<User?> reloadCurrentUser() async {
    try {
      await _auth.currentUser?.reload();
    } catch (_) {}
    return _auth.currentUser;
  }

  // Sends a "reset your password" link. The link opens a Firebase page
  // where the user types their new password.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AppException(_message(e.code));
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Turns Firebase error codes into simple messages
  String _message(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered';
      case 'invalid-email':
        return 'Enter a valid email';
      case 'weak-password':
        return 'Password must be at least 6 characters';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Wrong email or password';
      case 'network-request-failed':
        return 'No internet connection';
      case 'too-many-requests':
        return 'Too many attempts. Try again later';
      case 'user-disabled':
        return 'This account has been disabled';
      default:
        return 'Something went wrong ($code)';
    }
  }
}
