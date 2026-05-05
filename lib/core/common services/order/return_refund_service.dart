import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/order/return_refund_model.dart';
import 'package:sadhana_cart/core/enums/return_status_enum.dart';
import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';

/// Service to handle Shiprocket returns and refund processing
class ReturnRefundService {
  static const String userCollection = 'users';
  static const String returnsCollection = 'returns';
  static const String ordersCollection = 'orders';

  /// ─────────────────── STEP 1: REQUEST RETURN ───────────────────
  /// Called when user initiates return from order details
  static Future<String?> requestReturn({
    required String orderId,
    required String productId,
    required String productName,
    required double refundAmount,
    required String reason,
    required List<String>? returnNotes,
    required List<String>? returnImageUrls,
    required WidgetRef ref,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appCustomerId = ref.read(userProvider)?.customerId;
      final userId = firebaseUid ?? appCustomerId;

      if (userId == null) {
        log('requestReturn: No authenticated user');
        return null;
      }

      // Generate return ID
      final returnRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .doc();

      final returnInfo = ReturnRefundInfo(
        returnId: returnRef.id,
        orderId: orderId,
        productId: productId,
        productName: productName,
        refundAmount: refundAmount,
        reason: reason,
        returnNotes: returnNotes,
        returnImageUrls: returnImageUrls,
        returnStatus: ReturnStatus.returnRequested.label,
        requestedAt: Timestamp.now(),
      );

      await firestore.runTransaction((tx) async {
        // 1. Create return document
        tx.set(returnRef, returnInfo.toMap());

        // 2. Update order product's return status
        final orderRef = firestore
            .collection(userCollection)
            .doc(userId)
            .collection(ordersCollection)
            .doc(orderId);

        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': productId,
              'returnStatus': ReturnStatus.returnRequested.label,
            }
          ])
        });

        log('requestReturn: Return request created - ${returnRef.id}');
      });

      return returnRef.id;
    } catch (e, s) {
      log('requestReturn error: $e');
      log(s.toString());
      return null;
    }
  }

  /// ─────────────────── STEP 2: APPROVE RETURN (ADMIN) ───────────────────
  /// Called by admin to approve return request
  static Future<bool> approveReturn({
    required String userId,
    required String returnId,
    required WidgetRef ref,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final returnRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .doc(returnId);

      final returnSnap = await returnRef.get();
      if (!returnSnap.exists) {
        log('approveReturn: Return not found');
        return false;
      }

      final returnData = ReturnRefundInfo.fromMap(returnSnap.data()!);

      await firestore.runTransaction((tx) async {
        // 1. Update return status to approved
        tx.update(returnRef, {
          'returnStatus': ReturnStatus.approved.label,
          'approvedAt': Timestamp.now(),
        });

        // 2. Update order product status
        final orderRef = firestore
            .collection(userCollection)
            .doc(userId)
            .collection(ordersCollection)
            .doc(returnData.orderId);

        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': returnData.productId,
              'returnStatus': ReturnStatus.approved.label,
            }
          ])
        });

        log('approveReturn: Return approved - $returnId');
      });

      return true;
    } catch (e, s) {
      log('approveReturn error: $e');
      log(s.toString());
      return false;
    }
  }

  /// ─────────────────── STEP 3: REJECT RETURN (ADMIN) ───────────────────
  /// Called by admin to reject return request with reason
  static Future<bool> rejectReturn({
    required String userId,
    required String returnId,
    required String rejectionReason,
    required WidgetRef ref,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final returnRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .doc(returnId);

      final returnSnap = await returnRef.get();
      if (!returnSnap.exists) {
        log('rejectReturn: Return not found');
        return false;
      }

      final returnData = ReturnRefundInfo.fromMap(returnSnap.data()!);

      await firestore.runTransaction((tx) async {
        // 1. Update return status to rejected
        tx.update(returnRef, {
          'returnStatus': ReturnStatus.rejected.label,
          'rejectionReason': rejectionReason,
        });

        // 2. Update order product status
        final orderRef = firestore
            .collection(userCollection)
            .doc(userId)
            .collection(ordersCollection)
            .doc(returnData.orderId);

        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': returnData.productId,
              'returnStatus': ReturnStatus.rejected.label,
            }
          ])
        });

        log('rejectReturn: Return rejected - $returnId');
      });

      return true;
    } catch (e, s) {
      log('rejectReturn error: $e');
      log(s.toString());
      return false;
    }
  }

  /// ─────────────────── STEP 4: SCHEDULE PICKUP (SHIPROCKET) ───────────────────
  /// Called to create pickup with Shiprocket
  static Future<bool> schedulePickupWithShiprocket({
    required String userId,
    required String returnId,
    required String pickupAddress,
    required String pickupPhoneNumber,
    required WidgetRef ref,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final returnRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .doc(returnId);

      final returnSnap = await returnRef.get();
      if (!returnSnap.exists) return false;

      final returnData = ReturnRefundInfo.fromMap(returnSnap.data()!);

      // TODO: Call Shiprocket API to create pickup
      // This is a placeholder - replace with actual Shiprocket API call
      final shiprocketReturnId = DateTime.now().millisecondsSinceEpoch;
      final pickupToken = 'PICKUP_${returnId}_${DateTime.now().millisecondsSinceEpoch}';

      await firestore.runTransaction((tx) async {
        // 1. Update return with Shiprocket details
        tx.update(returnRef, {
          'returnStatus': ReturnStatus.pickupScheduled.label,
          'shiprocketReturnId': shiprocketReturnId,
          'shiprocketStatus': 'scheduled',
          'pickupToken': pickupToken,
        });

        // 2. Update order product status
        final orderRef = firestore
            .collection(userCollection)
            .doc(userId)
            .collection(ordersCollection)
            .doc(returnData.orderId);

        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': returnData.productId,
              'returnStatus': ReturnStatus.pickupScheduled.label,
            }
          ])
        });

        log('schedulePickupWithShiprocket: Pickup scheduled - $returnId');
      });

      return true;
    } catch (e, s) {
      log('schedulePickupWithShiprocket error: $e');
      log(s.toString());
      return false;
    }
  }

  /// ─────────────────── STEP 5: UPDATE PICKUP STATUS ───────────────────
  /// Called when Shiprocket webhook updates pickup status
  static Future<bool> updatePickupStatus({
    required String userId,
    required String returnId,
    required String newStatus, // scheduled, in_progress, completed, failed
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final returnRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .doc(returnId);

      final returnSnap = await returnRef.get();
      if (!returnSnap.exists) return false;

      final returnData = ReturnRefundInfo.fromMap(returnSnap.data()!);

      String? newReturnStatus;
      switch (newStatus.toLowerCase()) {
        case 'in_progress':
          newReturnStatus = ReturnStatus.pickupInProgress.label;
          break;
        case 'completed':
          newReturnStatus = ReturnStatus.pickupCompleted.label;
          break;
        default:
          newReturnStatus = ReturnStatus.pickupScheduled.label;
      }

      await firestore.runTransaction((tx) async {
        // 1. Update return with pickup status
        tx.update(returnRef, {
          'returnStatus': newReturnStatus,
          'shiprocketStatus': newStatus,
          if (newStatus.toLowerCase() == 'completed')
            'pickedupAt': Timestamp.now(),
        });

        // 2. Update order product status
        final orderRef = firestore
            .collection(userCollection)
            .doc(userId)
            .collection(ordersCollection)
            .doc(returnData.orderId);

        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': returnData.productId,
              'returnStatus': newReturnStatus,
            }
          ])
        });

        log('updatePickupStatus: Status updated - $returnId -> $newReturnStatus');
      });

      return true;
    } catch (e, s) {
      log('updatePickupStatus error: $e');
      log(s.toString());
      return false;
    }
  }

  /// ─────────────────── STEP 6: PROCESS REFUND ───────────────────
  /// Called after pickup is completed to process refund
  static Future<bool> processRefund({
    required String userId,
    required String returnId,
    required WidgetRef ref,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final returnRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .doc(returnId);

      final returnSnap = await returnRef.get();
      if (!returnSnap.exists) return false;

      final returnData = ReturnRefundInfo.fromMap(returnSnap.data()!);

      // TODO: Call payment gateway to process refund
      // This is a placeholder - replace with actual payment API call
      final isRefundSuccessful = true; // Simulate successful refund

      if (isRefundSuccessful) {
        await firestore.runTransaction((tx) async {
          // 1. Update return status to refunded
          tx.update(returnRef, {
            'returnStatus': ReturnStatus.refunded.label,
            'refundedAt': Timestamp.now(),
          });

          // 2. Update order product status
          final orderRef = firestore
              .collection(userCollection)
              .doc(userId)
              .collection(ordersCollection)
              .doc(returnData.orderId);

          tx.update(orderRef, {
            'products': FieldValue.arrayUnion([
              {
                'productId': returnData.productId,
                'returnStatus': ReturnStatus.refunded.label,
              }
            ])
          });

          // 3. Add wallet transaction for refund
          final walletTx = firestore
              .collection(userCollection)
              .doc(userId)
              .collection('wallet_transactions')
              .doc();

          tx.set(walletTx, {
            'type': 'credit',
            'coins': (returnData.refundAmount / 100).toInt(), // Convert to coins
            'rupees': returnData.refundAmount,
            'orderId': returnData.orderId,
            'returnId': returnId,
            'reason': 'Return Refund',
            'createdAt': FieldValue.serverTimestamp(),
          });

          log('processRefund: Refund processed - $returnId');
        });

        return true;
      }

    } catch (e, s) {
      log('processRefund error: $e');
      log(s.toString());
      return false;
    }
  }

  /// ─────────────────── CANCEL RETURN ───────────────────
  /// Called to cancel return before pickup
  static Future<bool> cancelReturn({
    required String userId,
    required String returnId,
  }) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final returnRef = firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .doc(returnId);

      final returnSnap = await returnRef.get();
      if (!returnSnap.exists) return false;

      final returnData = ReturnRefundInfo.fromMap(returnSnap.data()!);

      await firestore.runTransaction((tx) async {
        // 1. Update return status to cancelled
        tx.update(returnRef, {
          'returnStatus': ReturnStatus.cancelled.label,
        });

        // 2. Update order product status back to none
        final orderRef = firestore
            .collection(userCollection)
            .doc(userId)
            .collection(ordersCollection)
            .doc(returnData.orderId);

        tx.update(orderRef, {
          'products': FieldValue.arrayUnion([
            {
              'productId': returnData.productId,
              'returnStatus': ReturnStatus.none.label,
            }
          ])
        });

        log('cancelReturn: Return cancelled - $returnId');
      });

      return true;
    } catch (e, s) {
      log('cancelReturn error: $e');
      log(s.toString());
      return false;
    }
  }

  /// ─────────────────── FETCH RETURNS ───────────────────
  /// Get all returns for a user
  static Future<List<ReturnRefundInfo>> fetchUserReturns(
    String userId,
  ) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final q = await firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .get();

      final List<ReturnRefundInfo> returns = [];
      for (final doc in q.docs) {
        returns.add(ReturnRefundInfo.fromMap(doc.data()));
      }

      returns.sort((a, b) => b.requestedAt.toDate().compareTo(a.requestedAt.toDate()));

      return returns;
    } catch (e, s) {
      log('fetchUserReturns error: $e');
      log(s.toString());
      return [];
    }
  }

  /// ─────────────────── FETCH SINGLE RETURN ───────────────────
  static Future<ReturnRefundInfo?> fetchReturn(
    String userId,
    String returnId,
  ) async {
    try {
      final firestore = FirebaseFirestore.instance;

      final doc = await firestore
          .collection(userCollection)
          .doc(userId)
          .collection(returnsCollection)
          .doc(returnId)
          .get();

      if (!doc.exists) return null;

      return ReturnRefundInfo.fromMap(doc.data()!);
    } catch (e, s) {
      log('fetchReturn error: $e');
      log(s.toString());
      return null;
    }
  }
}

