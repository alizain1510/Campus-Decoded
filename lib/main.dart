import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'models/user_model.dart';
import 'services/notification_service.dart';
import 'utils/app_theme.dart';
import 'views/screens/admin_panel_screen.dart';
import 'views/screens/forgot_password_screen.dart';
import 'views/screens/home_screen.dart';
import 'views/screens/login_screen.dart';
import 'views/screens/signup_screen.dart';
import 'views/screens/splash_screen.dart';

// Folder structure (Module 3: business logic separated from UI):
//   models/       plain data classes (User, Post, Teacher, Course)
//   views/        screens and widgets: only what is shown on screen
//   controllers/  business logic + screen data (ChangeNotifier)
//   services/     wrappers around Firebase Auth and Cloud Messaging
//   repositories/ reading and writing Firestore collections
//   utils/        colours, theme, validators, error class

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Connects the app to your Firebase project
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Handles push notifications that arrive while the app is closed
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(const CampusDecodedApp());
}

class CampusDecodedApp extends StatelessWidget {
  const CampusDecodedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Campus Decoded',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/login': (context) => const LoginScreen(),
        '/signup': (context) => const SignupScreen(),
        // The Login screen passes the typed email as an argument
        '/forgot-password': (context) => ForgotPasswordScreen(
          initialEmail: ModalRoute.of(context)?.settings.arguments as String?,
        ),
        // Login / Splash send the logged-in user as the argument
        '/home': (context) => HomeScreen(
          user: ModalRoute.of(context)!.settings.arguments as UserModel,
        ),
        // Login / Splash send the admin here instead of Home
        '/admin': (context) => AdminPanelScreen(
          user: ModalRoute.of(context)!.settings.arguments as UserModel,
        ),
      },
    );
  }
}
