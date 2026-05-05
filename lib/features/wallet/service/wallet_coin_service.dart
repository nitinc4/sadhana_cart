import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';

class WalletCoinService {
  static final _db = FirebaseFirestore.instance;

  /// 🔍 Get available wallet coins
  static Future<int> getCoins({
    required String userId,
  }) async {
    final walletRef =
    _db.collection("users").doc(userId).collection("wallet").doc("data");

    final snap = await walletRef.get();

    if (!snap.exists) {
      return 0;
    }

    return (snap.data()?['coins'] ?? 0) as int;
  }

  /// 🔥 SAFELY deduct coins (transaction)
  static Future<void> deductCoins({
    required String userId,
    required int coins,
    required String orderId,
  }) async {
    final walletRef =
    _db.collection("users").doc(userId).collection("wallet").doc("data");

    final txnRef =
    _db.collection("users").doc(userId).collection("wallet_transactions");

    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(walletRef);

      final currentCoins = (snapshot.data()?['coins'] ?? 0) as int;

      if (currentCoins < coins) {
        throw Exception("Not enough wallet coins");
      }

      transaction.set(walletRef, {
        "coins": currentCoins - coins,
      }, SetOptions(merge: true));

      transaction.set(txnRef.doc(), {
        "type": "debit",
        "coins": coins,
        "reason": "Order $orderId",
        "orderId": orderId,
        "createdAt": FieldValue.serverTimestamp(),
      });

      log('Wallet deduct: user=$userId, before=$currentCoins, deducted=$coins, after=${currentCoins - coins}');
    });
  }

  /// 🎁 Add coins
  static Future<void> addCoins({
    required String userId,
    required int coins,
    required String reason,
    String? orderId,
  }) async {
    final walletRef =
    _db.collection("users").doc(userId).collection("wallet").doc("data");

    final txnRef =
    _db.collection("users").doc(userId).collection("wallet_transactions");

    await _db.runTransaction((transaction) async {
      final snap = await transaction.get(walletRef);
      final current = (snap.data()?['coins'] ?? 0) as int;

      transaction.set(walletRef, {
        "coins": current + coins,
      }, SetOptions(merge: true));

      final txnData = {
        "type": "credit",
        "coins": coins,
        "reason": reason,
        "createdAt": FieldValue.serverTimestamp(),
      };

      if (orderId != null) txnData['orderId'] = orderId;

      transaction.set(txnRef.doc(), txnData);

      log('Wallet add: user=$userId, before=$current, added=$coins, after=${current + coins}');
    });
  }

  static Future<void> initWallet(String uid) async {
    final walletDoc =
    _db.collection('users').doc(uid).collection('wallet').doc('data');

    final snap = await walletDoc.get();

    if (!snap.exists) {
      await walletDoc.set({
        'coins': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      log('Initialized wallet for user=$uid');
    }
  }
}
