import 'dart:async';
import 'dart:developer';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/helper/hive_helper.dart';

class AuthNotifier extends StateNotifier<bool> {
  static String isLoggedInKey = 'isLoggedIn';
  late StreamSubscription<User?> _authSubscription;

  AuthNotifier() : super(false) {
    _initializeAuth();
  }

  /// Initialize auth state by checking Firebase auth state (source of truth)
  Future<void> _initializeAuth() async {
    try {
      // First check Firebase auth state (source of truth)
      final currentUser = FirebaseAuth.instance.currentUser;
      final isLoggedIn = currentUser != null;

      // Update local state
      state = isLoggedIn;

      // Sync to Hive for offline support
      await HiveHelper.storeLocalData<bool>(key: isLoggedInKey, value: isLoggedIn);

      log('AuthNotifier: Initialized with Firebase state: $isLoggedIn (uid: ${currentUser?.uid ?? "none"})');

      // Listen to Firebase auth state changes going forward
      _listenToAuthChanges();
    } catch (e) {
      log('AuthNotifier: Error initializing auth: $e');
      // Fallback to Hive
      final hiveValue = await HiveHelper.getLocalData<bool>(key: isLoggedInKey);
      state = hiveValue ?? false;
    }
  }

  /// Listen to Firebase auth state changes
  void _listenToAuthChanges() {
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
      (User? user) {
        final isLoggedIn = user != null;
        log('AuthNotifier: Auth state changed - logged in: $isLoggedIn (uid: ${user?.uid ?? "none"})');

        // Update state when Firebase auth changes
        if (state != isLoggedIn) {
          state = isLoggedIn;
          // Sync to Hive
          HiveHelper.storeLocalData<bool>(key: isLoggedInKey, value: isLoggedIn);
        }
      },
      onError: (error) {
        log('AuthNotifier: Auth state listener error: $error');
      },
    );
  }

  Future<void> login() async {
    // Firebase auth state will trigger authStateChanges listener
    // This method is mainly for explicit state updates
    state = true;
    await HiveHelper.storeLocalData<bool>(key: isLoggedInKey, value: true);
    log('AuthNotifier: Explicit login called');
  }

  Future<void> logout() async {
    // Firebase auth state will trigger authStateChanges listener
    // This method is mainly for explicit state updates
    state = false;
    await HiveHelper.storeLocalData<bool>(key: isLoggedInKey, value: false);
    log('AuthNotifier: Explicit logout called');
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, bool>((ref) {
  return AuthNotifier();
});
