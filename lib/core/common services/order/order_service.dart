import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';
import '../../common model/order/order_model.dart';
import '../../common model/product/product_model.dart';
import '../../common repo/order/order_notifier.dart';
import 'package:sadhana_cart/core/enums/order_status_enums.dart';
import 'package:sadhana_cart/core/enums/return_flow_enum.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';

class OrderService {
  static const String userCollection = 'users';

  /// 1% cashback on total amount
  static int _rewardFromAmount(double amount) {
    return (amount * 0.01).floor();
  }

  // ───────────────────── MULTI PRODUCT ORDER ─────────────────────

  static Future<bool> addMultipleProductOrder({
    required double totalAmount,
    required double payableAmount,
    required int usedCoins,
    required String address,
    required int phoneNumber,
    required double latitude,
    required double longitude,
    required int quantity,
    required List<OrderProductModel> products,
    required Timestamp createdAt,
    required WidgetRef ref,
    required String paymentMethod,
    String? explicitUserId,
    String? paymentId, String? razorpayOfferId,
    String? couponCode, double? discountAmount,
    required double shippingCharges,
  }) async {
    final firestore = FirebaseFirestore.instance;

    final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
    final appCustomerId = ref.read(userProvider)?.customerId;
    final currentUser = explicitUserId ?? firebaseUid ?? appCustomerId;

    if (currentUser == null || currentUser.isEmpty) {
      log('addMultipleProductOrder: no authenticated user');
      return false;
    }

    final orderRef = firestore
        .collection(userCollection)
        .doc(currentUser)
        .collection('orders')
        .doc();

    final orderModel = OrderModel(
      orderId: orderRef.id,
      userId: currentUser,
      quantity: quantity,
      totalAmount: totalAmount,
      address: address,
      phoneNumber: phoneNumber,
      latitude: latitude,
      longitude: longitude,
      orderStatus: OrderStatusEnums.pending.label,
      orderDate: Timestamp.now(),
      createdAt: createdAt,
      products: products,
      paymentMethod: paymentMethod,
      razorpayOfferId: razorpayOfferId,
      couponCode: couponCode,
      discountAmount: discountAmount,
      paymentId: paymentId,
      shippingCharges: shippingCharges,
      payableAmount: payableAmount,
      usedCoins: usedCoins,
      // if you store payableAmount & usedCoins in OrderModel, add fields there too
    );

    final walletDoc = firestore
        .collection('users')
        .doc(currentUser)
        .collection('wallet')
        .doc('data');

    final walletTx = firestore
        .collection('users')
        .doc(currentUser)
        .collection('wallet_transactions');

    // 1% cashback on original total
    final int rewardCoins = _rewardFromAmount(totalAmount);

    try {
      await firestore.runTransaction((tx) async {
        // 1. Read wallet
        final snap = await tx.get(walletDoc);

        // 2. Save order
        tx.set(orderRef, orderModel.toMap());
        int currentCoins = 0;
        if (snap.exists) {
          final data = snap.data() as Map<String, dynamic>;
          currentCoins = (data['coins'] ?? 0) as int;
        }

        // 3. Apply used coins but not more than current balance
        final int appliedUsedCoins =
        usedCoins > currentCoins ? currentCoins : usedCoins;

        // 4. New wallet balance = current - used + reward
        int afterCoins = currentCoins - appliedUsedCoins;
        afterCoins += rewardCoins;

        log("MULTI currentCoins: $currentCoins");
        log("MULTI usedCoins (applied): $appliedUsedCoins");
        log("MULTI rewardCoins: $rewardCoins");
        log("MULTI afterCoins: $afterCoins");

        // 5. Update wallet document
        tx.set(
          walletDoc,
          {
            'coins': afterCoins,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        // Sync with root user document for backwards compatibility
        tx.set(
          firestore.collection('users').doc(currentUser),
          {
            'walletCoins': afterCoins,
          },
          SetOptions(merge: true),
        );

        // 6. Wallet transactions history

        // Debit entry for used coins
        if (appliedUsedCoins > 0) {
          tx.set(walletTx.doc(), {
            'type': 'debit',
            'coins': appliedUsedCoins,
            'orderId': orderRef.id,
            'reason': 'Order Payment',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        // Credit entry for reward coins
        if (rewardCoins > 0) {
          tx.set(walletTx.doc(), {
            'type': 'credit',
            'coins': rewardCoins,
            'rupees': rewardCoins * 100, // if 1 coin = ₹100, else adjust
            'orderId': orderRef.id,
            'reason': 'Order Cashback',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      });

      // 7. Update local state providers
      ref.read(orderProvider.notifier).addOrder(order: orderModel);
      ref.read(currentOrderIdProvider.notifier).state = orderRef.id;

      return true;
    } catch (e, s) {
      log("addMultipleProductOrder failed: $e");
      log(s.toString());
      return false;
    }
  }

  // ───────────────────── SINGLE PRODUCT ORDER (WITH WALLET CASHBACK) ─────────────────────

  static Future<bool> addSingleOrder({
    required double totalAmount,
    required int phoneNumber,
    required String address,
    required double latitude,
    required double longitude,
    required int quantity,
    required OrderProductModel product,
    required Timestamp createdAt,
    required WidgetRef ref,
    required String selectedSizeFromUser,
    required String paymentMethod,
    String? paymentId,
    String? razorpayOfferId,
    String? couponCode,
    double? discountAmount,
    double? payableAmount,
    int? usedCoins,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
    final appCustomerId = ref.read(userProvider)?.customerId;
    final currentUser = firebaseUid ?? appCustomerId;

    if (currentUser == null || currentUser.isEmpty) {
      log('addSingleOrder: no authenticated user');
      return false;
    }

    final orderRef = firestore
        .collection(userCollection)
        .doc(currentUser)
        .collection('orders')
        .doc();

    final orderModel = OrderModel(
      orderId: orderRef.id,
      userId: currentUser,
      quantity: quantity,
      totalAmount: totalAmount,
      address: address,
      phoneNumber: phoneNumber,
      latitude: latitude,
      longitude: longitude,
      products: [product],
      createdAt: createdAt,
      selectedSize: selectedSizeFromUser,
      paymentMethod: paymentMethod,
      razorpayOfferId: razorpayOfferId,
      couponCode: couponCode,
      discountAmount: discountAmount,
      payableAmount: payableAmount,
      usedCoins: usedCoins,
      paymentId: paymentId,
      orderDate: Timestamp.now(),
      orderStatus: OrderStatusEnums.pending.label,
    );

    final walletDoc = firestore
        .collection('users')
        .doc(currentUser)
        .collection('wallet')
        .doc('data');

    final walletTx = firestore
        .collection('users')
        .doc(currentUser)
        .collection('wallet_transactions');

    final int rewardCoins = _rewardFromAmount(totalAmount);

    try {
      await firestore.runTransaction((tx) async {
        final snap = await tx.get(walletDoc);
        int currentCoins = 0;
        if (snap.exists) {
          final data = snap.data() as Map<String, dynamic>;
          currentCoins = (data['coins'] ?? 0) as int;
        }

        tx.set(orderRef, orderModel.toMap());

        final int appliedUsedCoins = (usedCoins ?? 0) > currentCoins ? currentCoins : (usedCoins ?? 0);
        int afterCoins = currentCoins - appliedUsedCoins;
        afterCoins += rewardCoins;

        log("SINGLE currentCoins: $currentCoins");
        log("SINGLE usedCoins (applied): $appliedUsedCoins");
        log("SINGLE rewardCoins: $rewardCoins");
        log("SINGLE afterCoins: $afterCoins");

        tx.set(
          walletDoc,
          {
            'coins': afterCoins,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        // Sync with root user document for backwards compatibility
        tx.set(
          firestore.collection('users').doc(currentUser),
          {
            'walletCoins': afterCoins,
          },
          SetOptions(merge: true),
        );

        if (appliedUsedCoins > 0) {
          tx.set(walletTx.doc(), {
            'type': 'debit',
            'coins': appliedUsedCoins,
            'orderId': orderRef.id,
            'reason': 'Order Payment',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }

        if (rewardCoins > 0) {
          tx.set(walletTx.doc(), {
            'type': 'credit',
            'coins': rewardCoins,
            'rupees': rewardCoins * 100,
            'orderId': orderRef.id,
            'reason': 'Order Cashback',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      });

      ref.read(orderProvider.notifier).addOrder(order: orderModel);
      ref.read(currentOrderIdProvider.notifier).state = orderRef.id;

      return true;
    } catch (e, s) {
      log("addSingleOrder failed: $e");
      log(s.toString());
      return false;
    }
  }

  // ───────────────────── SINGLE PRODUCT ORDER WITHOUT WALLET (COD) ─────────────────────

  static Future<bool> addSingleOrderWithoutWallet({
    required double totalAmount,
    required int phoneNumber,
    required String address,
    required double latitude,
    required double longitude,
    required int quantity,
    required OrderProductModel product,
    required Timestamp createdAt,
    required WidgetRef ref,
    required String selectedSizeFromUser,
    required String paymentMethod,
    String? couponCode,
    double? discountAmount,
    double? payableAmount,
    int? usedCoins,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
    final appCustomerId = ref.read(userProvider)?.customerId;
    final currentUser = firebaseUid ?? appCustomerId;

    if (currentUser == null || currentUser.isEmpty) {
      log('addSingleOrderWithoutWallet: no authenticated user');
      return false;
    }

    final orderRef = firestore
        .collection(userCollection)
        .doc(currentUser)
        .collection('orders')
        .doc();

    final orderModel = OrderModel(
      orderId: orderRef.id,
      userId: currentUser,
      quantity: quantity,
      totalAmount: totalAmount,
      address: address,
      phoneNumber: phoneNumber,
      latitude: latitude,
      longitude: longitude,
      products: [product],
      createdAt: createdAt,
      selectedSize: selectedSizeFromUser,
      paymentMethod: paymentMethod,
      couponCode: couponCode,
      discountAmount: discountAmount,
      payableAmount: payableAmount,
      usedCoins: usedCoins,
      orderDate: Timestamp.now(),
      orderStatus: OrderStatusEnums.pending.label,
    );

    try {
      await firestore.runTransaction((tx) async {
        tx.set(orderRef, orderModel.toMap());
      });

      ref.read(orderProvider.notifier).addOrder(order: orderModel);
      ref.read(currentOrderIdProvider.notifier).state = orderRef.id;

      return true;
    } catch (e, s) {
      log("addSingleOrderWithoutWallet failed: $e");
      log(s.toString());
      return false;
    }
  }

  // ───────────────────── FETCH ORDERS ─────────────────────

  static Future<List<OrderModel>> fetchCustomerOrderDetailsWithRef(Ref ref) async {
    final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
    final appCustomerId = ref.read(userProvider)?.customerId;
    final effectiveUserId = firebaseUid ?? appCustomerId;
    final firestore = FirebaseFirestore.instance;

    if (effectiveUserId == null) return [];

    try {
      final q = await firestore
          .collection(userCollection)
          .doc(effectiveUserId)
          .collection('orders')
          .get();

      final List<OrderModel> result = [];
      for (final d in q.docs) {
        result.add(OrderModel.fromMap(d.data()));
      }

      result.sort(
            (a, b) => b.createdAt.toDate().compareTo(a.createdAt.toDate()),
      );

      return result;
    } catch (e, st) {
      log('[OrderService] Error fetching orders: $e');
      log(st.toString());
      return [];
    }
  }

  static Future<void> createShiprocketOrder({
    required String orderId,
    required String userId,
    required AddressModel address,
    required List<OrderProductModel> orderProducts,
    required String paymentMethod,
    required String billingEmail,
    String? userProfileName,
  }) async {
    try {
      final rawPhone = address.phoneNumber?.toString() ?? '';
      final cleanPhone = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanPhone.length < 10) throw Exception('Invalid phone number: \$rawPhone');

      final phoneForShiprocket = cleanPhone.length >= 10
          ? cleanPhone.substring(cleanPhone.length - 10)
          : cleanPhone;

      final groupedProducts = <String, List<OrderProductModel>>{};
      for (var p in orderProducts) {
        final loc = (p.pickup_location == null || p.pickup_location!.isEmpty) ? '' : p.pickup_location!;
        groupedProducts.putIfAbsent(loc, () => []).add(p);
      }

      final dio = Dio();
      final List<Map<String, dynamic>> shiprocketResponses = [];
      // ignore: unused_local_variable
      int locationIndex = 1;

      for (var entry in groupedProducts.entries) {
        final loc = entry.key;
        final itemsInLoc = entry.value;

        // Prioritize actively passed userProfileName over static address name
        final rawName = (userProfileName?.trim().isNotEmpty == true) ? userProfileName!.trim() : 
                        (address.name?.trim().isNotEmpty == true) ? address.name!.trim() : 
                        ((address.title?.trim().isNotEmpty == true) ? address.title!.trim() : "Customer");
        
        final nameParts = rawName.split(' ');
        final firstName = nameParts.first;
        final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : "Order";

        final orderData = {
          "order_id": groupedProducts.length > 1 ? "\$orderId-\$locationIndex" : orderId,
          "order_date": DateTime.now().toIso8601String().split("T")[0],
          "pickup_location": loc,
          "billing_customer_name": firstName,
          "billing_last_name": lastName,
          "billing_address": address.streetName,
          "billing_city": address.city,
          "billing_pincode": address.pinCode,
          "billing_state": address.state,
          "billing_country": "India",
          "billing_email": billingEmail.isNotEmpty ? billingEmail : "noreply@sadhana.com",
          "billing_phone": phoneForShiprocket,
          "shipping_is_billing": true,
          "order_items": itemsInLoc.map((p) {
            final qty = p.quantity ?? 1;
            final itemTotalPrice = p.price ?? 0;
            return {
              "name": p.name ?? "Product",
              "sku": p.sku ?? p.productid ?? "unknown_sku",
              "units": qty,
              "selling_price": (itemTotalPrice / qty).toString(),
            };
          }).toList(),
          "payment_method": paymentMethod == "COD" || paymentMethod == "Cash" ? "COD" : "Prepaid",
          "sub_total": itemsInLoc.fold<double>(0, (s, e) => s + (e.price ?? 0)).toString(),
          "length": 1, "breadth": 1, "height": 1, "weight": itemsInLoc.length * 0.5,
        };

        try {
          final response = await dio.post(
            "https://createshiprocketorder-cij4erke6a-uc.a.run.app",
            data: orderData,
            options: Options(headers: {"Content-Type": "application/json"}),
          );
          if (response.data != null) shiprocketResponses.add(Map<String, dynamic>.from(response.data));
        } on DioException catch (dioErr) {
          log("Shiprocket API DioError: ${dioErr.response?.data ?? dioErr.message}");
        } catch (e) {
          log("Shiprocket API logic Error: $e");
        }
        locationIndex++;
      }

      if (shiprocketResponses.isNotEmpty) {
        final mainRes = shiprocketResponses.first;
        await FirebaseFirestore.instance.collection('users').doc(userId).collection('orders').doc(orderId).update({
          "shipmentId": mainRes["shipment_id"],
          "shiprocketOrderId": mainRes["order_id"],
          "shiprocketStatus": mainRes["status"],
          "shiprocketRawResponse": mainRes,
          "allShiprocketOrders": shiprocketResponses,
          "shiprocketAttempted": true,
        });
      }
    } catch (e) {
      log("Shiprocket multi-product top-level error: \$e");
    }
  }

  // Placeholder
  static Future<void> savePurchasedProducts({
    required List<ProductModel> products,
    required AddressModel address,
    required String paymentMethod,
  }) async {}

  // ───────────────────── RETURN / REFUND FLOW ─────────────────────

  /// Step 1: User initiates return
  static Future<bool> requestReturn({
    required String orderId,
    required String productId,
    required double refundAmount,
    required String reason,
    required WidgetRef ref,
    String? notes,
  }) async {
    try {
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appCustomerId = ref.read(userProvider)?.customerId;
      final userId = firebaseUid ?? appCustomerId;

      if (userId == null) return false;

      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection('orders')
          .doc(orderId);

      await firestore.runTransaction((tx) async {
        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': productId,
              'returnStatus': ReturnFlowStatus.returnRequested.value,
              'returnInfo': {
                'reason': reason,
                'notes': notes ?? '',
                'requestedAt': FieldValue.serverTimestamp(),
                'refundAmount': refundAmount,
                'status': ReturnFlowStatus.returnRequested.value,
              }
            }
          ])
        });
      });

      log('Return requested: orderId=$orderId, productId=$productId');
      return true;
    } catch (e) {
      log('requestReturn error: $e');
      return false;
    }
  }

  /// Step 2: Admin approves return
  static Future<bool> approveReturn({
    required String orderId,
    required String productId,
    required WidgetRef ref,
  }) async {
    try {
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appCustomerId = ref.read(userProvider)?.customerId;
      final userId = firebaseUid ?? appCustomerId;

      if (userId == null) return false;

      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection('orders')
          .doc(orderId);

      await firestore.runTransaction((tx) async {
        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': productId,
              'returnStatus': ReturnFlowStatus.approved.value,
              'returnInfo': {
                'status': ReturnFlowStatus.approved.value,
                'approvedAt': FieldValue.serverTimestamp(),
              }
            }
          ])
        });
      });

      log('Return approved: orderId=$orderId, productId=$productId');
      return true;
    } catch (e) {
      log('approveReturn error: $e');
      return false;
    }
  }

  /// Step 3: Admin rejects return
  static Future<bool> rejectReturn({
    required String orderId,
    required String productId,
    required String rejectionReason,
    required WidgetRef ref,
  }) async {
    try {
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appCustomerId = ref.read(userProvider)?.customerId;
      final userId = firebaseUid ?? appCustomerId;

      if (userId == null) return false;

      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection('orders')
          .doc(orderId);

      await firestore.runTransaction((tx) async {
        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': productId,
              'returnStatus': ReturnFlowStatus.rejected.value,
              'returnInfo': {
                'status': ReturnFlowStatus.rejected.value,
                'rejectionReason': rejectionReason,
                'rejectedAt': FieldValue.serverTimestamp(),
              }
            }
          ])
        });
      });

      log('Return rejected: orderId=$orderId, productId=$productId');
      return true;
    } catch (e) {
      log('rejectReturn error: $e');
      return false;
    }
  }

  /// Step 4: Schedule pickup with Shiprocket
  static Future<bool> schedulePickup({
    required String orderId,
    required String productId,
    required WidgetRef ref,
  }) async {
    try {
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appCustomerId = ref.read(userProvider)?.customerId;
      final userId = firebaseUid ?? appCustomerId;

      if (userId == null) return false;

      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection('orders')
          .doc(orderId);

      // TODO: Call Shiprocket API to create pickup
      final pickupToken = 'PICKUP_${orderId}_${DateTime.now().millisecondsSinceEpoch}';

      await firestore.runTransaction((tx) async {
        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': productId,
              'returnStatus': ReturnFlowStatus.pickupScheduled.value,
              'returnInfo': {
                'status': ReturnFlowStatus.pickupScheduled.value,
                'pickupToken': pickupToken,
                'pickupScheduledAt': FieldValue.serverTimestamp(),
              }
            }
          ])
        });
      });

      log('Pickup scheduled: orderId=$orderId, pickupToken=$pickupToken');
      return true;
    } catch (e) {
      log('schedulePickup error: $e');
      return false;
    }
  }

  /// Step 5: Mark pickup as completed
  static Future<bool> completePickup({
    required String orderId,
    required String productId,
    required WidgetRef ref,
  }) async {
    try {
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appCustomerId = ref.read(userProvider)?.customerId;
      final userId = firebaseUid ?? appCustomerId;

      if (userId == null) return false;

      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection('orders')
          .doc(orderId);

      await firestore.runTransaction((tx) async {
        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': productId,
              'returnStatus': ReturnFlowStatus.pickupCompleted.value,
              'returnInfo': {
                'status': ReturnFlowStatus.pickupCompleted.value,
                'pickupCompletedAt': FieldValue.serverTimestamp(),
              }
            }
          ])
        });
      });

      log('Pickup completed: orderId=$orderId');
      return true;
    } catch (e) {
      log('completePickup error: $e');
      return false;
    }
  }

  /// Step 6: Process refund to wallet
  static Future<bool> processRefund({
    required String orderId,
    required String productId,
    required double refundAmount,
    required WidgetRef ref,
  }) async {
    try {
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appCustomerId = ref.read(userProvider)?.customerId;
      final userId = firebaseUid ?? appCustomerId;

      if (userId == null) return false;

      final firestore = FirebaseFirestore.instance;

      // Calculate coins from refund amount (1 rupee = ~0.01 coins, adjust as needed)
      int refundCoins = (refundAmount / 100).toInt();

      await firestore.runTransaction((tx) async {
        // 1. Credit wallet
        final walletDoc = firestore
            .collection(userCollection)
            .doc(userId)
            .collection('wallet')
            .doc('data');

        final walletSnap = await tx.get(walletDoc);
        int currentCoins = 0;
        if (walletSnap.exists) {
          currentCoins = (walletSnap['coins'] ?? 0) as int;
        }

        // 2. Update order product status
        final orderRef = firestore
            .collection(userCollection)
            .doc(userId)
            .collection('orders')
            .doc(orderId);

        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': productId,
              'returnStatus': ReturnFlowStatus.refundCompleted.value,
              'returnInfo': {
                'status': ReturnFlowStatus.refundCompleted.value,
                'refundCompletedAt': FieldValue.serverTimestamp(),
              }
            }
          ])
        });

        tx.set(
          walletDoc,
          {
            'coins': currentCoins + refundCoins,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        // 3. Create wallet transaction
        final walletTx = firestore
            .collection(userCollection)
            .doc(userId)
            .collection('wallet_transactions')
            .doc();

        tx.set(walletTx, {
          'type': 'credit',
          'coins': refundCoins,
          'rupees': refundAmount,
          'orderId': orderId,
          'productId': productId,
          'reason': 'Return Refund',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      log('Refund processed: orderId=$orderId, amount=$refundAmount, coins=$refundCoins');
      return true;
    } catch (e) {
      log('processRefund error: $e');
      return false;
    }
  }

  /// Cancel return if not yet picked up
  static Future<bool> cancelReturn({
    required String orderId,
    required String productId,
    required WidgetRef ref,
  }) async {
    try {
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appCustomerId = ref.read(userProvider)?.customerId;
      final userId = firebaseUid ?? appCustomerId;

      if (userId == null) return false;

      final firestore = FirebaseFirestore.instance;
      final orderRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection('orders')
          .doc(orderId);

      await firestore.runTransaction((tx) async {
        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': productId,
              'returnStatus': ReturnFlowStatus.cancelled.value,
              'returnInfo': {
                'status': ReturnFlowStatus.cancelled.value,
                'cancelledAt': FieldValue.serverTimestamp(),
              }
            }
          ])
        });
      });

      log('Return cancelled: orderId=$orderId');
      return true;
    } catch (e) {
      log('cancelReturn error: $e');
      return false;
    }
  }
}
