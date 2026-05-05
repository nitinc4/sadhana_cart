/// Enum for return status flow
enum ReturnStatus {
  none,                    // No return requested
  returnRequested,         // User initiated return
  approvalPending,         // Admin reviewing return request
  approved,                // Return approved by admin
  pickupScheduled,         // Shiprocket pickup scheduled
  pickupInProgress,        // Pickup in progress
  pickupCompleted,         // Item picked up
  refundPending,           // Awaiting payment gateway refund
  refunded,                // Successfully refunded to customer
  rejected,                // Return rejected by admin
  cancelled,               // Return cancelled by customer
}

extension ReturnStatusExtension on ReturnStatus {
  String get label {
    switch (this) {
      case ReturnStatus.none:
        return 'none';
      case ReturnStatus.returnRequested:
        return 'return_requested';
      case ReturnStatus.approvalPending:
        return 'approval_pending';
      case ReturnStatus.approved:
        return 'approved';
      case ReturnStatus.pickupScheduled:
        return 'pickup_scheduled';
      case ReturnStatus.pickupInProgress:
        return 'pickup_in_progress';
      case ReturnStatus.pickupCompleted:
        return 'pickup_completed';
      case ReturnStatus.refundPending:
        return 'refund_pending';
      case ReturnStatus.refunded:
        return 'refunded';
      case ReturnStatus.rejected:
        return 'rejected';
      case ReturnStatus.cancelled:
        return 'cancelled';
    }
  }

  String get displayName {
    switch (this) {
      case ReturnStatus.none:
        return 'No Return';
      case ReturnStatus.returnRequested:
        return 'Return Requested';
      case ReturnStatus.approvalPending:
        return 'Awaiting Approval';
      case ReturnStatus.approved:
        return 'Approved';
      case ReturnStatus.pickupScheduled:
        return 'Pickup Scheduled';
      case ReturnStatus.pickupInProgress:
        return 'Pickup In Progress';
      case ReturnStatus.pickupCompleted:
        return 'Pickup Completed';
      case ReturnStatus.refundPending:
        return 'Refund Processing';
      case ReturnStatus.refunded:
        return 'Refunded Successfully';
      case ReturnStatus.rejected:
        return 'Return Rejected';
      case ReturnStatus.cancelled:
        return 'Return Cancelled';
    }
  }

  String get description {
    switch (this) {
      case ReturnStatus.none:
        return 'No return requested for this product';
      case ReturnStatus.returnRequested:
        return 'Your return request has been received. We will review it shortly.';
      case ReturnStatus.approvalPending:
        return 'We are reviewing your return request. This usually takes 1-2 business days.';
      case ReturnStatus.approved:
        return 'Your return has been approved! A pickup will be scheduled soon.';
      case ReturnStatus.pickupScheduled:
        return 'Our partner is scheduling a pickup. You will receive the pickup details soon.';
      case ReturnStatus.pickupInProgress:
        return 'The pickup is in progress. Please keep the item ready.';
      case ReturnStatus.pickupCompleted:
        return 'Item has been picked up successfully. Refund will be processed shortly.';
      case ReturnStatus.refundPending:
        return 'We are processing your refund. It will be credited within 5-7 business days.';
      case ReturnStatus.refunded:
        return 'Refund has been successfully processed. Check your payment account.';
      case ReturnStatus.rejected:
        return 'Your return request has been rejected. Please contact support for details.';
      case ReturnStatus.cancelled:
        return 'Return request has been cancelled.';
    }
  }

  static ReturnStatus fromLabel(String label) {
    return ReturnStatus.values.firstWhere(
      (e) => e.label == label,
      orElse: () => ReturnStatus.none,
    );
  }
}

