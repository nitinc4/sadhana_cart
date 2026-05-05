import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/helper/numeric_parser.dart';

class Offer {
  final String id;
  final String title;
  final String description;
  final double discountPercent;
  final double discountAmount;
  final double maxDiscount;
  final double minOrderAmount;
  final double maxOrderAmount;
  final bool isBankOffer;
  final bool isRazorpay;
  final List<String> paymentMethods;
  final String promotionType;
  final DateTime? startAt;
  final DateTime? endAt;

  Offer({
    required this.id,
    required this.title,
    required this.description,
    this.discountPercent = 0,
    this.discountAmount = 0,
    this.maxDiscount = 0,
    this.minOrderAmount = 0,
    this.maxOrderAmount = 0,
    this.isBankOffer = false,
    this.isRazorpay = false,
    this.paymentMethods = const [],
    this.promotionType = '',
    this.startAt,
    this.endAt,
  });

  factory Offer.fromMap(String id, Map<String, dynamic> data, {bool isRazorpay = false}) {
    List<String> methods = [];
    if (data['paymentMethods'] is List) {
      methods = List<String>.from(data['paymentMethods']);
    } else if (data['paymentMethods'] is String) {
      methods = (data['paymentMethods'] as String).split(',').map((e) => e.trim()).toList();
    }

    // Adapt to Cloud Functions schema (discountType/discountValue)
    double dPercent = 0;
    double dAmount = 0;
    
    if (data.containsKey('discountType') || data.containsKey('offerType')) {
      final type = data['discountType']?.toString().toLowerCase() ?? '';
      final value = NumericParser.parseDouble(data['discountValue'] ?? data['discountWorth']);
      if (type == 'percentage') {
        dPercent = value;
      } else if (type == 'fixed' || type == 'flat' || type == 'instant') {
        dAmount = value;
      }
    } else {
      // Fallback to original fields
      dPercent = NumericParser.parseDouble(data['discountPercent']);
      dAmount = NumericParser.parseDouble(data['discountAmount']);
    }

    // Bank detection
    final bankName = data['bankName']?.toString();
    final isBank = data['isBankOffer'] == true || bankName != null;

    return Offer(
      id: id,
      title: data['title'] ?? data['code'] ?? data['offerName'] ?? '',
      description: data['description'] ?? data['displayText'] ?? '',
      discountPercent: dPercent,
      discountAmount: dAmount,
      maxDiscount: NumericParser.parseDouble(data['maxDiscount'] ?? data['maximumDiscount'] ?? data['maxCashback']),
      minOrderAmount: NumericParser.parseDouble(data['minOrderAmount'] ?? data['minPayment']),
      maxOrderAmount: NumericParser.parseDouble(data['maxOrderAmount'] ?? data['maxPayment']),
      isBankOffer: isBank,
      isRazorpay: isRazorpay,
      paymentMethods: methods,
      promotionType: data['promotionType'] ?? (isBank ? 'Bank Offer' : 'Discount'),
      startAt: (data['startAt'] is Timestamp) ? (data['startAt'] as Timestamp).toDate() : null,
      endAt: (data['endAt'] is Timestamp) ? (data['endAt'] as Timestamp).toDate() : null,
    );
  }

  double calculateDiscount(double amount) {
    if (amount < minOrderAmount) return 0;
    if (maxOrderAmount > 0 && amount > maxOrderAmount) return 0;

    double discount = 0;
    if (discountPercent > 0) {
      discount = amount * (discountPercent / 100);
      if (maxDiscount > 0 && discount > maxDiscount) {
        discount = maxDiscount;
      }
    } else {
      discount = discountAmount;
    }
    return discount;
  }
}

final razorpayOfferIdProvider = StateProvider<String?>((ref) => null);

final razorpayLiveOffersProvider = StreamProvider<List<Offer>>((ref) {
  return FirebaseFirestore.instance
      .collection('razorpay_offers')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .where((doc) {
            final data = doc.data();
            final status = (data['status'] ?? '').toString().toLowerCase();
            final isActive = data['isActive'] == true || status == 'live' || status == 'enabled' || status == 'active';
            return isActive;
          })
          .map((doc) => Offer.fromMap(doc.id, doc.data(), isRazorpay: true))
          .toList());
});

final generalCouponsProvider = StreamProvider<List<Offer>>((ref) {
  return FirebaseFirestore.instance
      .collection('coupons')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .where((doc) {
            final data = doc.data();
            final status = (data['status'] ?? '').toString().toLowerCase();
            final isActive = data['isActive'] == true || status == 'live' || status == 'enabled' || status == 'active';
            return isActive;
          })
          .map((doc) => Offer.fromMap(doc.id, doc.data(), isRazorpay: false))
          .toList());
});

final allAvailableOffersProvider = Provider<AsyncValue<List<Offer>>>((ref) {
  final razorpay = ref.watch(razorpayLiveOffersProvider);
  final general = ref.watch(generalCouponsProvider);

  if (razorpay is AsyncLoading || general is AsyncLoading) return const AsyncLoading();
  if (razorpay is AsyncError) return AsyncError(razorpay.error!, razorpay.stackTrace!);
  if (general is AsyncError) return AsyncError(general.error!, general.stackTrace!);

  final all = [...(razorpay.value ?? []), ...(general.value ?? [])];
  // Deduplicate by ID
  final unique = <String, Offer>{};
  for (var o in all) {
    unique[o.id] = o;
  }
  return AsyncData(unique.values.toList());
});
