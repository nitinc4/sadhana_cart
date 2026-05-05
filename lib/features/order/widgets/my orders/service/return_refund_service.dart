import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';

/// Custom exception for clearer domain-level error handling
class ReturnRefundException implements Exception {
  final String message;

  ReturnRefundException(this.message);

  @override
  String toString() => 'ReturnRefundException: $message';
}

class ReturnRefundService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ============================================================
  // 🔁 UPDATE RETURN STATUS
  // ============================================================
  //
  // This ONLY updates the return request status.
  // All wallet credit / refund logic is handled in backend
  // via Firestore trigger (autoCompleteRefund).
  //
  // Allowed statuses:
  // - return_requested
  // - refund_approved
  // - pickup_scheduled
  // - picked_up
  // - refund_completed (backend only ideally)
  // - return_rejected
  //
  // ============================================================
  static Future<void> updateReturnStatus({
    required String userId,
    required String returnId,
    required String newStatus,
  }) async {
    try {
      final returnRef = _db
          .collection('users')
          .doc(userId)
          .collection('return_requests')
          .doc(returnId);

      final snapshot = await returnRef.get();

      if (!snapshot.exists) {
        throw ReturnRefundException("Return request not found.");
      }

      final currentStatus = snapshot.data()?['status']?.toString();

      // Prevent invalid downgrade
      if (currentStatus == "refund_completed") {
        throw ReturnRefundException(
          "Refund already completed. Status cannot be modified.",
        );
      }

      await returnRef.update({
        "status": newStatus,
        "updatedAt": FieldValue.serverTimestamp(),
      });

      developer.log(
        "Return status updated successfully: $returnId → $newStatus",
      );

    } on FirebaseException catch (e) {
      developer.log("Firestore error: ${e.message}");
      throw ReturnRefundException(
        e.message ?? "Failed to update return status.",
      );
    } catch (e) {
      developer.log("Unexpected error: $e");
      throw ReturnRefundException(
        "Something went wrong while updating return status.",
      );
    }
  }

  // ============================================================
  // ✅ APPROVE RETURN (ADMIN ACTION)
  // ============================================================
  //
  // This sets status to refund_approved.
  // Backend trigger will automatically:
  //   → credit wallet
  //   → update order product
  //   → mark refund_completed
  //
  // ============================================================
  static Future<void> approveReturn({
    required String userId,
    required String returnId,
  }) async {
    try {
      await updateReturnStatus(
        userId: userId,
        returnId: returnId,
        newStatus: "refund_approved",
      );
    } catch (e) {
      rethrow;
    }
  }

  // ============================================================
  // ❌ REJECT RETURN (ADMIN ACTION)
  // ============================================================
  static Future<void> rejectReturn({
    required String userId,
    required String returnId,
    String? rejectionReason,
  }) async {
    try {
      final returnRef = _db
          .collection('users')
          .doc(userId)
          .collection('return_requests')
          .doc(returnId);

      await returnRef.update({
        "status": "return_rejected",
        "rejectionReason": rejectionReason ?? "Rejected by admin",
        "updatedAt": FieldValue.serverTimestamp(),
      });

      developer.log("Return rejected: $returnId");

    } on FirebaseException catch (e) {
      throw ReturnRefundException(
        e.message ?? "Failed to reject return.",
      );
    } catch (_) {
      throw ReturnRefundException(
        "Something went wrong while rejecting return.",
      );
    }
  }

  // ============================================================
  // 📦 MARK PICKUP SCHEDULED
  // ============================================================
  static Future<void> markPickupScheduled({
    required String userId,
    required String returnId,
  }) async {
    await updateReturnStatus(
      userId: userId,
      returnId: returnId,
      newStatus: "pickup_scheduled",
    );
  }

  // ============================================================
  // 📦 MARK PICKED UP
  // ============================================================
  static Future<void> markPickedUp({
    required String userId,
    required String returnId,
  }) async {
    await updateReturnStatus(
      userId: userId,
      returnId: returnId,
      newStatus: "picked_up",
    );
  }
}
