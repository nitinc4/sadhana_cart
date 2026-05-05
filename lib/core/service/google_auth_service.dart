import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sadhana_cart/core/common services/customer/customer_service.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';

class GoogleLoginService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  static Future<bool> signInWithGoogle({required BuildContext context}) async {
    try {
      // 🔐 This must be your OAuth client id
      await _googleSignIn.initialize(
        serverClientId:
        "126398142924-t5s8i5vnvlh2v4fdhohfrpitin6bvcp6.apps.googleusercontent.com",
      );

      final GoogleSignInAccount googleUser =
      await _googleSignIn.authenticate(scopeHint: ['email']);

      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      final userCred =
      await FirebaseAuth.instance.signInWithCredential(credential);

      final user = userCred.user;
      if (user == null) return false;

      await CustomerService.createUserProfile(
        name: user.displayName ?? 'User',
        email: user.email ?? '',
        profileImage: user.photoURL ?? '',
      );

      showCustomSnackbar(
        context: context,
        message: 'Signed in as ${user.email}',
        type: ToastType.success,
      );

      return true;
    } catch (e, st) {
      log("Google Sign-In Error: $e");
      log("StackTrace: $st");
      showCustomSnackbar(
        context: context,
        message: 'Google sign-in failed',
        type: ToastType.error,
      );
      return false;
    }
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await FirebaseAuth.instance.signOut();
  }
}
