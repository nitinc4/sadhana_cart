import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sadhana_cart/core/helper/numeric_parser.dart';
import 'package:sadhana_cart/features/order/widgets/my orders/model/order_cancel_request_model.dart';
import 'package:sadhana_cart/core/enums/order_status_enums.dart';

class OrderUtilService {

  static CollectionReference _orderCancelRefForUser(String userId) =>
      FirebaseFirestore.instance.collection('users').doc(userId).collection('orderCancel');

  static CollectionReference _orderRefForUser(String userId) =>
      FirebaseFirestore.instance.collection('users').doc(userId).collection('orders');

  static Future<bool> cancelOrder({
    int? shiprocketOrderId,
    String? orderDocId,
    required String reason,
    required dynamic ref,
    bool needsReconcile = false,
    int? shipmentId,
    Map<String, dynamic>? shiprocketAttemptedResponse,
  }) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser?.uid;
      if (currentUser == null) {
        // Not authenticated
        throw Exception('User not authenticated');
      }

      final orderCancelRef = _orderCancelRefForUser(currentUser);
      final docRef = orderCancelRef.doc();
      final cancelForm = OrderCancelRequestModel(
        cancelledBy: null,
        requestedAt: Timestamp.now(),
        requestId: docRef.id,
        userId: currentUser,
        orderId: shiprocketOrderId,
        orderDocId: orderDocId,
        reason: reason,
        needsReconcile: needsReconcile,
        shipmentId: shipmentId,
        shiprocketAttemptedResponse: shiprocketAttemptedResponse,
      );

      await docRef.set(cancelForm.toMap());

      // Update the actual order document to reflect cancellation and (if applicable) refund
      if (orderDocId != null && orderDocId.isNotEmpty) {
        try {
          final orderRef = _orderRefForUser(currentUser).doc(orderDocId);
          final orderSnap = await orderRef.get();

          double refundAmount = 0.0;
          bool shouldRefundToWallet = false;

          if (orderSnap.exists) {
            final data = orderSnap.data() as Map<String, dynamic>;
            // Try common fields for amount
            refundAmount = NumericParser.parseDouble(data['totalAmount']) != 0.0 
                ? NumericParser.parseDouble(data['totalAmount']) 
                : NumericParser.parseDouble(data['amount']);

            final paymentMethod = (data['paymentMethod'] ?? '').toString().toLowerCase();
            final paymentId = (data['paymentId'] ?? '').toString();

            // Decide whether to refund: treat as paid online if paymentId present or method implies prepaid
            final knownOnline = ['upi', 'razorpay', 'paytm', 'phonepe', 'wallet', 'coins', 'card', 'netbanking', 'online', 'prepaid'];
            final isCod = paymentMethod.contains('cod') || paymentMethod.contains('cash');
            final isOnline = paymentId.isNotEmpty || knownOnline.any((k) => paymentMethod.contains(k));

            shouldRefundToWallet = isOnline && !isCod;
          }

          final updateData = <String, dynamic>{
            'orderStatus': OrderStatusEnums.cancelled.label,
            'cancelledAt': FieldValue.serverTimestamp(),
            if (shouldRefundToWallet) 'refundStatus': 'processed',
            if (shouldRefundToWallet) 'refundMethod': 'wallet',
            if (shouldRefundToWallet) 'refundAmount': refundAmount,
            if (needsReconcile) 'needsReconcile': true,
          };

          if (updateData.isNotEmpty) {
            await orderRef.update(updateData);
          }

          // If refund is required, credit user's wallet and write a wallet transaction
          if (shouldRefundToWallet && refundAmount > 0) {
            try {
              final userRef = FirebaseFirestore.instance.collection('users').doc(currentUser);
              final walletTxRef = userRef.collection('wallet_transactions').doc();
              final walletDocRef = userRef.collection('wallet').doc('data'); // must match WalletService and walletProvider

              final batch = FirebaseFirestore.instance.batch();
              // Ensure wallet doc exists (create with coins=0) to avoid unexpected increment behavior
              final walletSnap = await walletDocRef.get();
              if (!walletSnap.exists) {
                await walletDocRef.set({'coins': 0, 'createdAt': FieldValue.serverTimestamp()});
              }

              // Update root user walletBalance (keeps CustomerModel in sync) and wallet 'coins' used by wallet UI
              final int refundVal = refundAmount.round();
              batch.set(userRef, {'walletBalance': FieldValue.increment(refundVal)}, SetOptions(merge: true));
              batch.set(walletDocRef, {'coins': FieldValue.increment(refundVal)}, SetOptions(merge: true));

              // Wallet transaction history
              batch.set(walletTxRef, {
                'type': 'credit',
                'amount': refundVal,
                'coins': refundVal,
                'reason': 'Refund for cancelled order $orderDocId',
                'orderId': orderDocId,
                'createdAt': FieldValue.serverTimestamp(),
              });

              // Add to notifications collection (for backend-style sync)
              final notifyRef = userRef.collection('notifications').doc();
              batch.set(notifyRef, {
                'title': 'Cancellation Refund 💰',
                'message': '₹$refundVal has been refunded to your wallet for order #$orderDocId.',
                'type': 'cancel_refund',
                'referenceId': orderDocId,
                'read': false,
                'createdAt': FieldValue.serverTimestamp(),
              });

              await batch.commit();
            } catch (e) {
              log('OrderUtilService.cancelOrder: failed to credit wallet: $e');
              // continue — don't fail cancel because refund write failed; it can be retried
            }
          }
        } catch (e) {
          log('OrderUtilService.cancelOrder: failed updating order doc: $e');
        }
      }

      return true;
    } catch (e) {
      log('OrderUtilService.cancelOrder error: $e');
      throw Exception('Failed to cancel order: $e');
    }
  }

  static Future<List<OrderCancelRequestModel>> getAllRequest() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser?.uid;
      if (currentUser == null) throw Exception('User not authenticated');
      final QuerySnapshot querySnapshot = await _orderCancelRefForUser(currentUser).get();
      return querySnapshot.docs
          .map((e) => OrderCancelRequestModel.fromMap(e.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      log('OrderUtilService.getAllRequest error: $e');
      throw Exception('Failed to get order cancel requests: $e');
    }
  }

  static Future<bool> changeOrderStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      // Update by 'orderId' field under the authenticated user's orders collection
      final currentUser = FirebaseAuth.instance.currentUser?.uid;
      if (currentUser == null) {
        log('changeOrderStatus: no authenticated user; cannot update order status for $orderId');
        return false;
      }

      final ordersRef = _orderRefForUser(currentUser);
      // Query for documents where orderId field equals provided orderId
      final querySnapshot = await ordersRef.where('orderId', isEqualTo: orderId).get();
      if (querySnapshot.docs.isEmpty) {
        // Try numeric fallback if orderId might be stored as a number in legacy data
        final orderIdNumber = int.tryParse(orderId);
        if (orderIdNumber != null) {
          final numQuery = await ordersRef.where('orderId', isEqualTo: orderIdNumber).get();
          if (numQuery.docs.isNotEmpty) {
            for (final doc in numQuery.docs) {
              await doc.reference.update({"orderStatus": status});
            }
            return true;
          }
        }

        log('changeOrderStatus: order with orderId=$orderId not found under user $currentUser');
        return false;
      }

      for (final doc in querySnapshot.docs) {
        await doc.reference.update({"orderStatus": status});
      }

      return true;
    } catch (e) {
      log('OrderUtilService.changeOrderStatus error: $e');
      throw Exception('Failed to update order status: $e');
    }
  }
}
