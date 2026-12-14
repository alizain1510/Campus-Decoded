import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../repositories/user_repository.dart';
import '../services/auth_service.dart';
import '../utils/app_exception.dart';
import '../utils/validators.dart';

// Business logic for Splash, Login, Signup, Forgot Password and Log Out.
// Screens call these methods and only decide what to show.
class AuthController extends ChangeNotifier {
  final AuthService _authService = AuthService.instance;
  final UserRepository _userRepository = UserRepository.instance;

  bool isLoading = false; // true while a request is running

  void _setLoading(bool value) {
    isLoading = value;
    notifyListeners(); // tells the screen to redraw
  }

  // Loads (or creates on first login) the Firestore profile of a user
  Future<UserModel> _loadProfile(String uid, String? name, String? email) {
    return _userRepository.getOrCreateProfile(
      uid: uid,
      fullName: name ?? 'Student',
      email: email ?? '',
    );
  }

  // SIGN UP: university emails only. Creates the account, sends the
  // verification email and signs out again. The profile and anonymous ID
  // are created on the first (verified) login.
  Future<void> signUp(String fullName, String email, String password) async {
    if (!Validators.isUniversityEmail(email)) {
      throw AppException(
        'Only ${Validators.universityDomain} emails can register',
      );
    }
    _setLoading(true);
    try {
      final user = await _authService.createAccount(
        fullName.trim(),
        email.trim(),
        password,
      );
      await _authService.sendVerificationEmail(user);
      await _authService.signOut();
    } finally {
      _setLoading(false);
    }
  }

  // LOG IN: blocked until the email link has been clicked.
  // Throws EmailNotVerifiedException in that case.
  Future<UserModel> login(String email, String password) async {
    _setLoading(true);
    try {
      final user = await _authService.signIn(email.trim(), password);
      if (!user.emailVerified) {
        await _authService.signOut();
        throw EmailNotVerifiedException();
      }
      return await _loadProfile(user.uid, user.displayName, user.email);
    } finally {
      _setLoading(false);
    }
  }

  // Sends the verification email again. Firebase only lets a signed-in
  // user ask for it, so we sign in, send it, and sign out again.
  Future<void> resendVerificationEmail(String email, String password) async {
    final user = await _authService.signIn(email.trim(), password);
    await _authService.sendVerificationEmail(user);
    await _authService.signOut();
  }

  // FORGOT PASSWORD
  Future<void> sendPasswordReset(String email) async {
    _setLoading(true);
    try {
      await _authService.sendPasswordResetEmail(email.trim());
    } finally {
      _setLoading(false);
    }
  }

  // SPLASH: is someone already logged in (and verified)?
  Future<UserModel?> getLoggedInUser() async {
    final user = await _authService.reloadCurrentUser();
    if (user == null) return null;
    if (!user.emailVerified) {
      await _authService.signOut();
      return null;
    }
    return await _loadProfile(user.uid, user.displayName, user.email);
  }

  // LOG OUT
  Future<void> logout() async {
    await _authService.signOut();
  }
}
