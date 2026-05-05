/// Return reasons as simple strings
const List<String> RETURN_REASONS = [
  'Defective/Damaged Product',
  'Not as Described',
  'Wrong Item Received',
  'Changed Mind',
  'Product Quality Issue',
  'Size/Fit Issue',
];

/// Return status flow - matches your OrderProductModel.returnStatus
enum ReturnFlowStatus {
  none,                    // No return
  returnRequested,         // User wants to return
  approvalPending,         // Admin reviewing
  approved,                // Admin approved
  pickupScheduled,         // Shiprocket pickup scheduled
  pickupCompleted,         // Item picked up
  refundProcessing,        // Processing refund
  refundCompleted,         // Refund done
  rejected,                // Admin rejected
  cancelled,               // User cancelled
}

extension ReturnFlowStatusExt on ReturnFlowStatus {
  String get value {
    return toString().split('.').last;
  }

  String get display {
    switch (this) {
      case ReturnFlowStatus.none:
        return 'No Return';
      case ReturnFlowStatus.returnRequested:
        return 'Return Requested';
      case ReturnFlowStatus.approvalPending:
        return 'Awaiting Approval';
      case ReturnFlowStatus.approved:
        return 'Approved';
      case ReturnFlowStatus.pickupScheduled:
        return 'Pickup Scheduled';
      case ReturnFlowStatus.pickupCompleted:
        return 'Picked Up';
      case ReturnFlowStatus.refundProcessing:
        return 'Refund Processing';
      case ReturnFlowStatus.refundCompleted:
        return 'Refunded ✓';
      case ReturnFlowStatus.rejected:
        return 'Rejected';
      case ReturnFlowStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get explanation {
    switch (this) {
      case ReturnFlowStatus.none:
        return 'No return requested';
      case ReturnFlowStatus.returnRequested:
        return 'Your request has been received. Waiting for admin review.';
      case ReturnFlowStatus.approvalPending:
        return 'We are reviewing your return request.';
      case ReturnFlowStatus.approved:
        return 'Your return has been approved. Pickup will be scheduled.';
      case ReturnFlowStatus.pickupScheduled:
        return 'Pickup is scheduled. Check your SMS for pickup details.';
      case ReturnFlowStatus.pickupCompleted:
        return 'Item has been picked up. Refund will be processed soon.';
      case ReturnFlowStatus.refundProcessing:
        return 'Your refund is being processed. Please wait.';
      case ReturnFlowStatus.refundCompleted:
        return 'Refund has been completed to your wallet!';
      case ReturnFlowStatus.rejected:
        return 'Your return request was not approved.';
      case ReturnFlowStatus.cancelled:
        return 'You cancelled this return request.';
    }
  }
}

