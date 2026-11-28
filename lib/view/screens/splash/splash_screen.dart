import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../controller/user_controller.dart';
import '../../../services/local_storage/app_prefs.dart';
import '../../../utils/app_colors.dart';
import '../auth/login_screen.dart';
import '../onboarding/onboarding_screen.dart';

/// First screen: decides where the app starts.
///   signed in            -> their home screen (no login again)
///   onboarding seen      -> login
///   first time           -> onboarding
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    // Wait until Firebase has restored the saved sign-in.
    final user = await FirebaseAuth.instance
        .authStateChanges()
        .first
        .timeout(const Duration(seconds: 5), onTimeout: () => null);

    if (user != null) {
      await Get.find<UserController>().goAfterAuth(fallbackToLogin: true);
      return;
    }
    final seen = await AppPrefs.onboardingSeen();
    Get.offAll(() => seen ? const LoginScreen() : const OnboardingScreen());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 20,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                gradient: AppColors.brandGradient,
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(
                Icons.work_outline_rounded,
                size: 40,
                color: AppColors.onPrimary,
              ),
            ),
            const Text(
              'CareerMate',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
