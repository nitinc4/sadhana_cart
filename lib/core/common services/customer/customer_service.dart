import 'dart:developer';
import 'dart:io';
import 'dart:math' hide log;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/customer/customer_model.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/avoid_null_values.dart';
import 'package:sadhana_cart/core/helper/firebase_message_helper.dart';
import 'package:sadhana_cart/core/helper/firebase_storage_helper.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';

enum ReferralResult { success, alreadyReferred, invalidCode, selfReferral, error }

class CustomerService {
  static const String customer = 'users';
  static final CollectionReference customerRef =
      FirebaseFirestore.instance.collection(customer);
  static String get _uid => FirebaseAuth.instance.currentUser!.uid;

  // Helper function to generate random digits
  static String _generateRandomDigits(int length) {
    final random = Random();
    return List.generate(length, (_) => random.nextInt(10).toString()).join();
  }

  static Future<bool> isReferralCodeValid(String referralCode) async {
    try {
      if (referralCode.trim().isEmpty) return false;
      final code = referralCode.trim().toUpperCase();
      final qs = await customerRef.where('referralCode', isEqualTo: code).limit(1).get();
      return qs.docs.isNotEmpty;
    } catch (e) {
      log('isReferralCodeValid error: $e');
      return false;
    }
  }

  // ---------------- CREATE USER PROFILE ----------------
  static Future<bool> createUserProfile({
    required String name,
    required String email,
    String? profileImage,
  }) async {
    try {
      final uid = _uid;

      // Generate referral code: first 2 letters of name + 5 random digits
      final namePrefix = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase().padRight(2, 'X');
      final randomDigits = _generateRandomDigits(5);
      final referralCode = "$namePrefix$randomDigits";

      final token = await FirebaseMessageHelper.createFcmToken();

      final CustomerModel customerModel = CustomerModel(
        customerId: uid,
        name: name,
        email: email,
        contactNo: null,
        referralCode: referralCode,
        referredBy: null,
        gender: null,
        fcmToken: token,
        profileImage: profileImage,
        walletBalance: 0,
        walletCoins: 0,
        createdAt: DateTime.now(),
      );

      // 🔥 MERGE so doc is always created or updated
      await customerRef.doc(uid).set(
        customerModel.toMap(),
        SetOptions(merge: true),
      );

      return true;
    } catch (e) {
      log("createUserProfile error: $e");
      return false;
    }
  }

  // ---------------- UPDATE PROFILE ----------------
  static Future<bool> updateCustomerProfile({
    required WidgetRef ref,
    required BuildContext context,
    required String name,
    File? profileImage,
    required int contactNo,
    String? email,
    String? gender,
  }) async {
    try {
      ref.read(loadingProvider.notifier).state = true;

      final uid = _uid;

      String? imageUrl;
      if (profileImage != null) {
        imageUrl = await FirebaseStorageHelper.uploadImageToFirebaseStorage(
          file: profileImage,
        );
      }

      final customerModel = CustomerModel(
        customerId: uid,
        name: name,
        profileImage: imageUrl,
        email: email,
        contactNo: contactNo,
        gender: gender,
      );

      final cleanedData =
      AvoidNullValues.removeNullValuesDeep(customerModel.toMap());

      // 🔥 Use SET + MERGE instead of UPDATE
      await customerRef.doc(uid).set(cleanedData, SetOptions(merge: true));

      if (context.mounted) {
        showCustomSnackbar(
          type: ToastType.success,
          message: "Profile updated successfully",
          context: context,
        );
      }

      ref.read(loadingProvider.notifier).state = false;
      return true;
    } catch (e) {
      ref.read(loadingProvider.notifier).state = false;
      log("updateCustomerProfile error: $e");

      if (context.mounted) {
        showCustomSnackbar(
          context: context,
          message: "Failed to update profile",
          type: ToastType.error,
        );
      }
      return false;
    }
  }

  // ---------------- GET CURRENT USER ----------------
  static Future<CustomerModel?> getCurrentUserProfile() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return null;

      final doc = await customerRef.doc(uid).get();
      if (!doc.exists) return null;

      return CustomerModel.fromMap(doc.data() as Map<String, dynamic>);
    } catch (e) {
      log('getCurrentUserProfile error: $e');
      return null;
    }
  }

  // ---------------- REFERRAL ----------------
  static Future<ReferralResult> referCustomer({required String referralCode}) async {
    try {
      final uid = _uid;

      // prevent applying twice
      final meDoc = await customerRef.doc(uid).get();
      if (meDoc.exists) {
        final meData = meDoc.data() as Map<String, dynamic>;
        if (meData['referredBy'] != null) {
          // already referred
          return ReferralResult.alreadyReferred;
        }
      }

      // find referrer by referralCode
      final querySnapshot = await customerRef
          .where('referralCode', isEqualTo: referralCode)
          .get();

      if (querySnapshot.docs.isEmpty) return ReferralResult.invalidCode;

      final referrerDoc = querySnapshot.docs.first;
      final referrerId = referrerDoc.id;

      // prevent self-referral
      final myUid = uid;
      if (referrerId == myUid) return ReferralResult.selfReferral;

      // Both referrer and referee get 100 reward points
      final int rewardAmount = 100;

      // perform transaction: set referredBy for current user and increment both wallets
      final batch = FirebaseFirestore.instance.batch();

      // set referredBy on current user (referee)
      final meRef = customerRef.doc(uid);
      batch.set(meRef, {'referredBy': referralCode, 'walletBalance': FieldValue.increment(rewardAmount)}, SetOptions(merge: true));

      // increment referrer's walletBalance
      final refRef = customerRef.doc(referrerId);
      batch.set(refRef, {'walletBalance': FieldValue.increment(rewardAmount)}, SetOptions(merge: true));

      // Add wallet transaction record for referee (current user)
      final refereeWalletTxRef = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('wallet_transactions')
          .doc();

      batch.set(refereeWalletTxRef, {
        'type': 'credit',
        'amount': rewardAmount,
        'coins': rewardAmount, // For wallet service compatibility
        'reason': 'Referral reward',
        'referralCode': referralCode,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Add wallet transaction record for referrer
      final referrerWalletTxRef = FirebaseFirestore.instance
          .collection('users')
          .doc(referrerId)
          .collection('wallet_transactions')
          .doc();

      batch.set(referrerWalletTxRef, {
        'type': 'credit',
        'amount': rewardAmount,
        'coins': rewardAmount, // For wallet service compatibility
        'reason': 'Referral bonus',
        'referralCode': referralCode,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      return ReferralResult.success;
    } catch (e) {
      log("referCustomer error: $e");
      return ReferralResult.error;
    }
  }

  // Convert wallet rupees into wallet coins at 1:1 rate and reset walletBalance to 0
  static Future<bool> convertWalletToCoins({required int amountToConvert}) async {
    try {
      final uid = _uid;
      final userRef = customerRef.doc(uid);

      // Use a single transaction to update both the root user doc (walletBalance/walletCoins)
      // and the user's wallet subcollection (users/<uid>/wallet/data) so the coins become usable
      // by WalletService and other parts of the app immediately and atomically.
      return FirebaseFirestore.instance.runTransaction((tx) async {
        final snapshot = await tx.get(userRef);
        if (!snapshot.exists) return false;
        final data = snapshot.data() as Map<String, dynamic>;
        final currentBalance = data['walletBalance'] != null
            ? int.tryParse(data['walletBalance'].toString()) ?? 0
            : 0;
        final currentCoins = data['walletCoins'] != null
            ? int.tryParse(data['walletCoins'].toString()) ?? 0
            : 0;
        if (amountToConvert <= 0 || amountToConvert > currentBalance) return false;

        final newBalance = currentBalance - amountToConvert;
        final newCoins = currentCoins + amountToConvert; // 1:1

        // wallet subcollection doc where app reads/writes usable coins
        final walletDoc = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('wallet')
            .doc('data');

        final walletTx = FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('wallet_transactions');

        // read current wallet doc coins
        final walletSnap = await tx.get(walletDoc);
        final currentWalletCoins = walletSnap.exists
            ? (walletSnap.data()?['coins'] ?? 0) as int
            : 0;

        // 1) update root user doc fields
        tx.update(userRef, {
          'walletBalance': newBalance,
          'walletCoins': newCoins,
        });

        // 2) update wallet subcollection (usable coins)
        tx.set(walletDoc, {
          'coins': currentWalletCoins + amountToConvert,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // 3) add a wallet transaction record for history
        tx.set(walletTx.doc(), {
          'type': 'credit',
          'coins': amountToConvert,
          'reason': 'Converted from wallet balance',
          'createdAt': FieldValue.serverTimestamp(),
        });

        return true;
      });
    } catch (e) {
      log('convertWalletToCoins error: $e');
      return false;
    }
  }
}
