import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sadhana_cart/core/helper/numeric_parser.dart';

final walletProvider = StreamProvider<int>((ref) {
  final controller = StreamController<int>();

  StreamSubscription<User?>? authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? walletSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? rootSub;

  int? lastWalletCoins;
  int? lastRootCoins;

  void cancelInnerSubs() {
    walletSub?.cancel();
    walletSub = null;
    rootSub?.cancel();
    rootSub = null;
    lastWalletCoins = null;
    lastRootCoins = null;
  }

  authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
    // Cancel previous subscriptions when auth state changes
    cancelInnerSubs();

    if (user == null) {
      // Not signed in - emit 0
      try {
        controller.add(0);
      } catch (e, st) {
        controller.addError(e, st);
      }
      return;
    }

    final uid = user.uid;
    final walletDocStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('wallet')
        .doc('data')
        .snapshots();
    final rootUserStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots();

    walletSub = walletDocStream.listen((doc) {
      try {
        final data = doc.data();
        if (data != null && data['coins'] != null) {
          final coins = NumericParser.parseInt(data['coins']);
          lastWalletCoins = coins;
          controller.add(coins);
        } else if (lastRootCoins != null) {
          controller.add(lastRootCoins!);
        } else {
          controller.add(0);
        }
      } catch (e, st) {
        controller.addError(e, st);
      }
    }, onError: (e, st) => controller.addError(e, st));

    rootSub = rootUserStream.listen((doc) {
      try {
        final data = doc.data();
        if (data != null && data['walletCoins'] != null) {
          final coins = NumericParser.parseInt(data['walletCoins']);
          lastRootCoins = coins;
          if (lastWalletCoins == null) controller.add(coins);
        }
      } catch (e, st) {
        controller.addError(e, st);
      }
    }, onError: (e, st) => controller.addError(e, st));
  }, onError: (e, st) => controller.addError(e, st));

  ref.onDispose(() async {
    await authSub?.cancel();
    await walletSub?.cancel();
    await rootSub?.cancel();
    await controller.close();
  });

  return controller.stream;
});

final useCoinsProvider = StateProvider<bool>((ref) => false);
final usedCoinsProvider = StateProvider<int>((ref) => 0);
