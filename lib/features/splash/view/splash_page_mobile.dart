import 'dart:developer';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';

import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/features/onboard/view/onboard_page_mobile.dart';
import 'package:sadhana_cart/features/bottom nav/view/bottom_nav_option.dart';
import 'package:sadhana_cart/core/common repo/auth/onboard_notifier.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';

class SplashPageMobile extends ConsumerStatefulWidget {
  const SplashPageMobile({super.key});

  @override
  ConsumerState<SplashPageMobile> createState() =>
      _SplashPageMobileState();
}

class _SplashPageMobileState extends ConsumerState<SplashPageMobile> {

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    log("Splash: Starting splash init...");

    final stopwatch = Stopwatch()..start();

    // Minimum splash delay (3 seconds to show splash screen properly)
    const minSplashDuration = Duration(milliseconds: 2000);

    if (!mounted) return;

    try {
      // 🔥 Check Firebase auth state FIRST (source of truth)
      final user = FirebaseAuth.instance.currentUser;
      final isLoggedIn = user != null;

      log("Splash: Firebase auth check - logged in: $isLoggedIn (uid: ${user?.uid ?? "none"})");

      // Update auth state in notifier
      if (isLoggedIn) {
        ref.read(authNotifierProvider.notifier).login();
      } else {
        ref.read(authNotifierProvider.notifier).logout();
      }

      // Trigger initialization of recently viewed products from storage
      log("Splash: Initializing recently viewed products...");
      ref.read(userRecentlyViewedNotifierProvider);

      final hasSeenOnboard =
      await ref.read(onboardProvider.future);

      log("Splash: Onboarding status: $hasSeenOnboard, Logged in: $isLoggedIn");

      if (!mounted) return;

      // Calculate remaining time needed for minimum splash duration
      final elapsedTime = stopwatch.elapsed;
      final remainingTime = minSplashDuration - elapsedTime;

      if (remainingTime.inMilliseconds > 0) {
        await Future.delayed(remainingTime);
      }

      // If user is NOT logged in, show onboarding (regardless of hasSeenOnboard)
      if (!isLoggedIn) {
        navigateToReplacement(
          context: context,
          screen: const OnboardPageMobile(),
        );
        return;
      }

      // If user IS logged in, skip onboarding and go to home
      navigateToReplacement(
        context: context,
        screen: const BottomNavOption(),
      );
    } catch (e) {
      log("Splash error: $e");

      if (!mounted) return;

      navigateToReplacement(
        context: context,
        screen: const OnboardPageMobile(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context)
                  .colorScheme
                  .primary
                  .withOpacity(0.1),
              Theme.of(context).colorScheme.surface,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [

              /// 🔹 Animated Logo
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 800),
                curve: Curves.elasticOut,
                builder: (context, value, child) {
                  return Transform.scale(
                    scale: value,
                    child: Image.asset(
                      AppImages.appLogo,
                      height: size.height * 0.25,
                    ),
                  );
                },
              ),

              const SizedBox(height: 40),

              /// 🔹 Lottie Circle Loader
              Lottie.asset(
                'assets/lottie/circle-loading.json',
                width: 120,
                height: 120,
                repeat: true,
                animate: true,
                fit: BoxFit.contain,
              ),

              const SizedBox(height: 20),

              /// 🔹 Loading Text
              Text(
                "Loading...",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
