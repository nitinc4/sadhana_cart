import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/helper/string_helper.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/profile/widget/payment/model/wallet_model.dart';
import 'package:sadhana_cart/features/profile/widget/payment/view model/wallet_notifier.dart';

class WalletCardService {
  static const String walletCollection = 'wallet';

  static final CollectionReference walletRef =
  FirebaseFirestore.instance.collection(walletCollection);

  static String get userId =>
      FirebaseAuth.instance.currentUser!.uid;

  /// -------------------------
  /// 💳 ADD CARD (SAFE)
  /// -------------------------
  static Future<bool> addWallet({
    required BuildContext context,
    required String maskedNumber,
    required String expiryDate,
    required String cardHolderName,
    required String cardBrand,
    required String last4Digits,
    required String color,
    required WidgetRef ref,

    /// 🔐 Token from payment gateway (NOT CVV)
    required String tokenId,
  }) async {
    try {
      ref.read(walletLoader.notifier).state = true;

      final docRef = walletRef.doc();
      final masked = StringHelper.maskCardNumber(maskedNumber);

      final WalletModel walletModel = WalletModel(
        cardId: docRef.id,
        customerId: userId,
        maskedNumber: masked,
        last4Digits: last4Digits,
        expiryDate: expiryDate,
        cardHolderName: cardHolderName,
        cardBrand: cardBrand,
        color: color,
        tokenId: tokenId,
      );

      await docRef.set(walletModel.toMap());

      if (context.mounted) {
        showCustomSnackbar(
          message: "Card saved successfully",
          context: context,
          type: ToastType.success,
        );
      }

      await ref.read(walletStateProvider.notifier).fetchWallet();


      ref.read(walletLoader.notifier).state = false;
      return true;
    } catch (e) {
      ref.read(walletLoader.notifier).state = false;
      log("Add card error: $e");

      if (context.mounted) {
        showCustomSnackbar(
          context: context,
          message: "Failed to save card",
          type: ToastType.error,
        );
      }
      return false;
    }
  }

  /// -------------------------
  /// 🗑 DELETE CARD
  /// -------------------------
  static Future<bool> deleteWallet({
    required String cardId,
    required WidgetRef ref,
  }) async {
    try {
      final snapshot = await walletRef
          .where('cardId', isEqualTo: cardId)
          .where('customerId', isEqualTo: userId)
          .get();

      if (snapshot.docs.isNotEmpty) {
        await snapshot.docs.first.reference.delete();
        await ref.read(walletStateProvider.notifier).fetchWallet();

        return true;
      }
    } catch (e) {
      log("Delete card error: $e");
    }
    return false;
  }

  /// -------------------------
  /// 📥 FETCH SAVED CARDS
  /// -------------------------
  static Future<List<WalletModel>> fetchWallet() async {
    try {
      final snapshot = await walletRef
          .where("customerId", isEqualTo: userId)
          .get();

      return snapshot.docs
          .map((e) =>
          WalletModel.fromMap(e.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      log("Fetch wallet error: $e");
      return [];
    }
  }

  /// -------------------------
  /// ✏️ RENAME CARD (ONLY SAFE EDIT)
  /// -------------------------
  static Future<void> updateCardName({
    required String cardId,
    required String cardHolderName,
  }) async {
    final snapshot =
    await walletRef.where('cardId', isEqualTo: cardId).get();

    if (snapshot.docs.isNotEmpty) {
      await snapshot.docs.first.reference.update({
        'cardHolderName': cardHolderName,
      });
    }
  }
}
