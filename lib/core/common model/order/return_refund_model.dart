import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sadhana_cart/core/helper/numeric_parser.dart';

/// Return/Refund information model
class ReturnRefundInfo {
  final String returnId;
  final String orderId;
  final String productId;
  final String productName;
  final double refundAmount;
  final String reason;
  final List<String>? returnNotes;
  final List<String>? returnImageUrls;
  final String returnStatus; // From ReturnStatus enum
  final Timestamp requestedAt;
  final Timestamp? approvedAt;
  final Timestamp? pickedupAt;
  final Timestamp? refundedAt;

  /// Shiprocket details
  final int? shiprocketReturnId;
  final String? shiprocketStatus;
  final String? pickupToken;
  final String? trackingId;

  /// Reason for refund denial (if rejected)
  final String? rejectionReason;

  ReturnRefundInfo({
    required this.returnId,
    required this.orderId,
    required this.productId,
    required this.productName,
    required this.refundAmount,
    required this.reason,
    this.returnNotes,
    this.returnImageUrls,
    required this.returnStatus,
    required this.requestedAt,
    this.approvedAt,
    this.pickedupAt,
    this.refundedAt,
    this.shiprocketReturnId,
    this.shiprocketStatus,
    this.pickupToken,
    this.trackingId,
    this.rejectionReason,
  });

  /// Copy with override capability
  ReturnRefundInfo copyWith({
    String? returnStatus,
    Timestamp? approvedAt,
    Timestamp? pickedupAt,
    Timestamp? refundedAt,
    int? shiprocketReturnId,
    String? shiprocketStatus,
    String? pickupToken,
    String? trackingId,
    String? rejectionReason,
  }) {
    return ReturnRefundInfo(
      returnId: returnId,
      orderId: orderId,
      productId: productId,
      productName: productName,
      refundAmount: refundAmount,
      reason: reason,
      returnNotes: returnNotes,
      returnImageUrls: returnImageUrls,
      returnStatus: returnStatus ?? this.returnStatus,
      requestedAt: requestedAt,
      approvedAt: approvedAt ?? this.approvedAt,
      pickedupAt: pickedupAt ?? this.pickedupAt,
      refundedAt: refundedAt ?? this.refundedAt,
      shiprocketReturnId: shiprocketReturnId ?? this.shiprocketReturnId,
      shiprocketStatus: shiprocketStatus ?? this.shiprocketStatus,
      pickupToken: pickupToken ?? this.pickupToken,
      trackingId: trackingId ?? this.trackingId,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'returnId': returnId,
      'orderId': orderId,
      'productId': productId,
      'productName': productName,
      'refundAmount': refundAmount,
      'reason': reason,
      'returnNotes': returnNotes ?? [],
      'returnImageUrls': returnImageUrls ?? [],
      'returnStatus': returnStatus,
      'requestedAt': requestedAt,
      'approvedAt': approvedAt,
      'pickedupAt': pickedupAt,
      'refundedAt': refundedAt,
      'shiprocketReturnId': shiprocketReturnId,
      'shiprocketStatus': shiprocketStatus,
      'pickupToken': pickupToken,
      'trackingId': trackingId,
      'rejectionReason': rejectionReason,
    };
  }

  /// Create from Firestore map
  factory ReturnRefundInfo.fromMap(Map<String, dynamic> map) {
    return ReturnRefundInfo(
      returnId: map['returnId'] ?? '',
      orderId: map['orderId'] ?? '',
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      refundAmount: NumericParser.parseDouble(map['refundAmount']),
      reason: map['reason'] ?? '',
      returnNotes: map['returnNotes'] != null
          ? List<String>.from(map['returnNotes'] ?? [])
          : null,
      returnImageUrls: map['returnImageUrls'] != null
          ? List<String>.from(map['returnImageUrls'] ?? [])
          : null,
      returnStatus: map['returnStatus'] ?? 'none',
      requestedAt: map['requestedAt'] ?? Timestamp.now(),
      approvedAt: map['approvedAt'],
      pickedupAt: map['pickedupAt'],
      refundedAt: map['refundedAt'],
      shiprocketReturnId: NumericParser.parseInt(map['shiprocketReturnId']),
      shiprocketStatus: map['shiprocketStatus'],
      pickupToken: map['pickupToken'],
      trackingId: map['trackingId'],
      rejectionReason: map['rejectionReason'],
    );
  }
}

