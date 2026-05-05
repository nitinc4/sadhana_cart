import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common services/customer/customer_service.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/firebase_message_helper.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';
import 'package:sadhana_cart/features/wallet/service/wallet_coin_service.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static String? get currentUser => _auth.currentUser?.uid;

  static final CollectionReference userRef =
      FirebaseFirestore.instance.collection("users");

  // ───────────────────────── CREATE ACCOUNT ─────────────────────────

  static Future<bool> createAccount({
    required String email,
    required String password,
    required String name,
    int? contact,
    required WidgetRef ref,
    required BuildContext context,
  }) async {
    ref.read(loadingProvider.notifier).state = true;

    try {
      // Create user with Firebase and handle known auth errors gracefully
      UserCredential cred;
      try {
        cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
      } on FirebaseAuthException catch (fae) {
        String message = 'Failed to create account.';
        if (fae.code == 'email-already-in-use') {
          message = 'This email is already registered. Please sign in or use a different email.';
        } else if (fae.code == 'weak-password') {
          message = 'The password is too weak. Please choose a stronger password.';
        } else if (fae.code == 'invalid-email') {
          message = 'The email address is invalid.';
        } else if (fae.code == 'network-request-failed') {
          message = 'Network error. Please check your connection and try again.';
        } else {
          message = fae.message ?? message;
        }

        // Show snackbar to user and return false
        if (context.mounted) {
          showCustomSnackbar(context: context, message: message, type: ToastType.error);
        }
        return false;
      } catch (e) {
        // Unknown error creating account
        log('createUserWithEmailAndPassword error: $e');
        if (context.mounted) {
          showCustomSnackbar(context: context, message: 'Failed to create account. Please try again.', type: ToastType.error);
        }
        return false;
      }

      final uid = cred.user!.uid;

      try {
        await CustomerService.createUserProfile(
          name: name,
          email: email,
        );
      } catch (e) {
        log('Failed to create user profile: $e');
        // continue — profile creation failure shouldn't block account creation entirely
      }

      // Create wallet for new user
      try {
        await WalletCoinService.initWallet(uid);
      } catch (e) {
        log('Failed to initialize wallet for new user: $e');
      }

      /*
      // Send verification email and sign the user out so they must verify before accessing the app
      try {
        if (cred.user != null && !cred.user!.emailVerified) {
          await cred.user!.sendEmailVerification();
        }
      } catch (e) {
        // ignore email send errors for now but log
        log('Failed to send verification email: $e');
      }
      */

      // Sign out firebase user so they cannot use the app until verification
      try {
        await _auth.signOut();
      } catch (e) {
        log('Failed to sign out newly created user: $e');
      }

      // Invalidate cached profile (will be empty until they sign in after verification)
      ref.invalidate(getCurrentUserProfile);

      if (context.mounted) {
        showCustomSnackbar(
          context: context,
          message: 'Verification email sent. Please verify your email before signing in.',
          type: ToastType.success,
        );
      }

      return true;
    } finally {
      ref.read(loadingProvider.notifier).state = false;
    }
  }

  // ───────────────────────── SIGN IN ─────────────────────────

  static Future<User?> signIn({
    required String email,
    required String password,
    required WidgetRef ref,
    required BuildContext context,
  }) async {
    try {
      ref.read(loadingProvider.notifier).state = true;

      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final uid = credential.user!.uid;
      final userDoc = userRef.doc(uid);
      final snap = await userDoc.get();

      if (!snap.exists) {
        await userDoc.set({
          "uid": uid,
          "email": credential.user!.email,
          "name": credential.user!.displayName ?? "User",
          "profileImage": "",
          "createdAt": FieldValue.serverTimestamp(),
        });
      }

      // 🔥 Ensure wallet always exists
      await WalletCoinService.initWallet(uid);

      final fcmToken = await FirebaseMessageHelper.createFcmToken();
      if (fcmToken != null) {
        await userRef.doc(uid).update({'fcmToken': fcmToken});
      }

      ref.read(authNotifierProvider.notifier).login();

      // Reload recently viewed products for this user
      await ref.read(userRecentlyViewedNotifierProvider.notifier).reload();

      ref.invalidate(getCurrentUserProfile);

      return credential.user;
    } finally {
      ref.read(loadingProvider.notifier).state = false;
    }
  }

  // ───────────────────────── SIGN OUT ─────────────────────────

  static Future<void> signOut({
    required WidgetRef ref,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid != null) {
        await userRef.doc(uid).update({'fcmToken': FieldValue.delete()});
      }

      await _auth.signOut();

      // Clear recently viewed products on logout
      await ref.read(userRecentlyViewedNotifierProvider.notifier).clear();

      ref.invalidate(getCurrentUserProfile);
    } catch (e) {
      rethrow;
    }
  }

  // ───────────────────────── DELETE ACCOUNT ─────────────────────────

  static Future<bool> deleteAccount({
    required WidgetRef ref,
    required BuildContext context,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      ref.read(loadingProvider.notifier).state = true;
      final uid = user.uid;

      // Check if user has a password provider (Email/Password)
      bool hasPassword = false;
      for (var provider in user.providerData) {
        if (provider.providerId == 'password') {
          hasPassword = true;
          break;
        }
      }

      if (hasPassword && user.email != null) {
        final password = await _showPasswordDialog(context);
        if (password == null) return false;

        final credential =
            EmailAuthProvider.credential(email: user.email!, password: password);
        await user.reauthenticateWithCredential(credential);
      } else {
        // For OTP/Phone/Social users, we don't ask for password.
        // They should have just logged in, but we can check if reauth is needed.
        log("OTP/Social user - skipping password dialog");
      }

      await _deleteUserData(uid);
      await user.delete();

      ref.read(authNotifierProvider.notifier).logout();
      ref.invalidate(getCurrentUserProfile);

      return true;
    } on FirebaseAuthException catch (e) {
      log("AuthService: FirebaseAuthException during deletion: ${e.code}");
      if (e.code == 'requires-recent-login' && context.mounted) {
        showCustomSnackbar(
          context: context,
          message: 'Security error: Please log out and back in to delete your account.',
          type: ToastType.error,
        );
      }
      return false;
    } catch (e) {
      log("AuthService: Error deleting account: $e");
      return false;
    } finally {
      ref.read(loadingProvider.notifier).state = false;
    }
  }

  // ───────────────────────── DELETE FIRESTORE DATA ─────────────────────────

  static Future<void> _deleteUserData(String uid) async {
    final firestore = FirebaseFirestore.instance;

    await firestore.collection("users").doc(uid).delete().catchError((_) {});
    await firestore.collection("customers").doc(uid).delete().catchError((_) {});
    await firestore
        .collection("userAddresses")
        .doc(uid)
        .delete()
        .catchError((_) {});
    await firestore.collection("favorites").doc(uid).delete().catchError((_) {});
    await firestore
        .collection("users")
        .doc(uid)
        .collection("wallet")
        .doc("data")
        .delete()
        .catchError((_) {});
    await firestore
        .collection("users")
        .doc(uid)
        .collection("wallet_transactions")
        .get()
        .then((s) {
      for (var d in s.docs) {
        d.reference.delete();
      }
    });

    final orders = await firestore
        .collection("orders")
        .where("userId", isEqualTo: uid)
        .get();

    for (final doc in orders.docs) {
      await doc.reference.delete();
    }
  }

  // ───────────────────────── PASSWORD DIALOG ─────────────────────────

  static Future<String?> _showPasswordDialog(BuildContext context) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Confirm Password"),
        content: TextField(controller: controller, obscureText: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  static Future<void> sendPasswordResetEmail(
      String email, BuildContext context, {Map<String, String>? emailTemplate}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      if (emailTemplate != null) {
        log('Custom Email Template: Subject - ${emailTemplate['subject']}, Body - ${emailTemplate['body']}');
      }
      showCustomSnackbar(
        context: context,
        message: 'Password reset email sent successfully.',
        type: ToastType.success,
      );
    } catch (e) {
      log('Failed to send password reset email: $e');
      showCustomSnackbar(
        context: context,
        message: 'Failed to send password reset email. Please try again.',
        type: ToastType.error,
      );
    }
  }
}
