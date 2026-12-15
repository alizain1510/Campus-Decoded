import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';

// Screen 1: shows the logo, app name and tagline for 3 seconds,
// then opens Home (if already logged in) or Login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthController _controller = AuthController();

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final minimumWait = Future.delayed(const Duration(seconds: 3));

    UserModel? user;
    try {
      user = await _controller.getLoggedInUser();
    } catch (_) {
      user = null; // if anything fails, just show Login
    }

    await minimumWait; // always show the splash for 3 seconds
    if (!mounted) return;

    if (user != null) {
      Navigator.pushReplacementNamed(
        context,
        user.isAdmin ? '/admin' : '/home',
        arguments: user,
      );
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.logoGreen,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/logo.png', width: 200, height: 200),
            const SizedBox(height: 16),
            const Text(
              'Campus Decoded',
              style: TextStyle(
                color: Color(0xFFF5F3E8),
                fontSize: 30,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Every Student Has A Voice.',
              style: TextStyle(color: Color(0xFFB8D4C6), fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}
