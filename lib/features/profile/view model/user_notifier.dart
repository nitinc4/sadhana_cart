import 'dart:developer';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/customer/customer_model.dart';

/// 🔥 Live profile stream that follows FirebaseAuth + Firestore
final getCurrentUserProfile =
StreamProvider.autoDispose<CustomerModel?>((ref) {
  final auth = FirebaseAuth.instance;

  late StreamController<CustomerModel?> controller;
  StreamSubscription<User?>? authSub;
  StreamSubscription<DocumentSnapshot>? docSub;

  controller = StreamController<CustomerModel?>.broadcast(onCancel: () {
    authSub?.cancel();
    docSub?.cancel();
  });

  void listenToUser(User? user) {
    docSub?.cancel();

    if (user == null) {
      log("🔥 getCurrentUserProfile → user logged out");
      controller.add(null);
      log("🔥 Emitted null user profile");
      return;
    }

    log("🔥 getCurrentUserProfile → uid: ${user.uid}");

    docSub = FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .snapshots()
        .listen((doc) {
      if (!doc.exists) {
        controller.add(null);
      } else {
        controller.add(CustomerModel.fromMap(doc.data()!));
        log("✅ Emitted user profile: ${doc.data()}");
      }
    });
  }

  authSub = auth.authStateChanges().listen(listenToUser);

  // initial state
  listenToUser(auth.currentUser);

  ref.onDispose(() {
    authSub?.cancel();
    docSub?.cancel();
    controller.close();
  });

  return controller.stream;
});


/// 🔥 Keeps compatibility with legacy code using userProvider
final userProvider = StateNotifierProvider<UserNotifier, CustomerModel?>(
      (ref) => UserNotifier(ref),
);

class UserNotifier extends StateNotifier<CustomerModel?> {
  final Ref ref;

  UserNotifier(this.ref) : super(null) {
    ref.listen<AsyncValue<CustomerModel?>>(
      getCurrentUserProfile,
          (previous, next) {
        next.whenData((user) {
          state = user;
          log("✅ userProvider updated → ${user?.name}");
        });
      },
    );
  }
}
