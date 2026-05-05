import 'dart:async';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common model/order/order_model.dart';
import 'package:sadhana_cart/core/common services/order/order_service.dart';
import 'package:sadhana_cart/core/common model/product/size_variant.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/features/order/view/order_confirmation_page.dart';
import 'package:sadhana_cart/features/wallet/provider/wallet_provider.dart';
import 'package:sadhana_cart/core/common repo/order/order_notifier.dart';
import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';
import 'package:sadhana_cart/core/helper/order_helper.dart';

import 'package:cloud_functions/cloud_functions.dart';

class PaymentController extends StateNotifier<AsyncValue<String?>> {
  late Razorpay _razorpay;
  Completer<String?>? _completer;

  PaymentController() : super(const AsyncValue.data(null)) {
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    _completer?.complete(response.paymentId);
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    _completer?.complete(null);
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _completer?.complete(null);
  }

  Future<String?> payAndWait({
    required double amount,
    required String contact,
    required String email,
    String? offerId,
  }) async {
    _completer = Completer<String?>();
    
    String? razorpayOrderId;
    try {
      final HttpsCallable callable = FirebaseFunctions.instanceFor(region: 'us-central1').httpsCallable('createRazorpayOrderLive');
      final response = await callable.call({
        'amount': amount,
        'currency': 'INR',
        'receipt': 'receipt_${DateTime.now().millisecondsSinceEpoch}',
      });
      
      if (response.data['success'] == true) {
        razorpayOrderId = response.data['orderId'];
      } else {
        log("Cloud Function Error: ${response.data['error']}");
        return null;
      }
    } catch (e) {
      log("Error calling createRazorpayOrderNew: $e");
      return null;
    }

    final options = {
      'key': 'rzp_live_SRuwxqek1NJhN6',
      'amount': (amount * 100).toInt(),
      'name': 'Sadhana Cart',
      'order_id': razorpayOrderId, // Added Order ID from server
      'currency': 'INR',
      'description': 'Purchase Order',
      'prefill': {
        'contact': contact == "null" ? "" : contact,
        'email': email
      },
      if (offerId != null && offerId.trim().isNotEmpty) 'offer_id': offerId.trim(),
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      log("Razorpay Error: $e");
      return null;
    }
    return _completer!.future;
  }

  Future<void> processPayment({
    required BuildContext context,
    required double amount,
    required String method,
    required AddressModel address,
    required ProductModel product,
    required int quantity,
    required String? size,
    required WidgetRef ref,
  }) async {
    String? paymentId;
    if (method == "ONLINE") {
      final userEmail =
          FirebaseAuth.instance.currentUser?.email ?? "customer@example.com";
      paymentId = await payAndWait(
        amount: amount,
        contact: address.phoneNumber.toString(),
        email: userEmail,
        offerId: ref.read(razorpayOfferIdProvider),
      );
      if (paymentId == null) {
        showCustomSnackbar(
          context: context,
          message: "Payment failed or cancelled",
          type: ToastType.error,
        );
        return;
      }
    }

    final orderProduct = OrderProductModel(
      productid: product.productid,
      name: product.name,
      price: (product.offerprice ?? product.price ?? 0).toDouble() * quantity,
      stock: product.stock ?? 0,
      quantity: quantity,
      images: product.images,
      sku: product.basesku,
      sizevariants: size != null
          ? [SizeVariant(size: size, stock: quantity)]
          : [],
    );

    final appliedOfferId = ref.read(razorpayOfferIdProvider);
    String? couponCode;
    double discountAmount = 0;
    
    if (appliedOfferId != null) {
      final offers = ref.read(allAvailableOffersProvider).valueOrNull ?? [];
      final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedOfferId, orElse: () => null);
      if (offer != null) {
        couponCode = offer.id;
        final baseTotal = (product.offerprice ?? product.price ?? 0) * quantity;
        discountAmount = offer.discountPercent > 0 ? (baseTotal * (offer.discountPercent / 100)) : offer.discountAmount;
      }
    }

    final productsTotal = (product.offerprice ?? product.price ?? 0).toDouble() * quantity;
    final usedCoins = ref.read(usedCoinsProvider);

    bool success = false;
    if (method == "COD") {
      success = await OrderService.addSingleOrder(
        totalAmount: productsTotal,
        phoneNumber: address.phoneNumber ?? 0,
        address:
            "${address.title}, ${address.streetName}, ${address.city}, ${address.state}, ${address.pinCode}",
        latitude: address.lattitude,
        longitude: address.longitude,
        quantity: quantity,
        product: orderProduct,
        createdAt: Timestamp.now(),
        ref: ref,
        selectedSizeFromUser: size ?? "N/A",
        paymentMethod: "COD",
        couponCode: couponCode,
        discountAmount: discountAmount,
        payableAmount: amount,
        usedCoins: usedCoins,
      );
    } else {
      success = await OrderService.addSingleOrder(
        totalAmount: productsTotal,
        phoneNumber: address.phoneNumber ?? 0,
        address:
            "${address.title}, ${address.streetName}, ${address.city}, ${address.state}, ${address.pinCode}",
        latitude: address.lattitude,
        longitude: address.longitude,
        quantity: quantity,
        product: orderProduct,
        createdAt: Timestamp.now(),
        ref: ref,
        selectedSizeFromUser: size ?? "N/A",
        paymentMethod: "ONLINE",
        paymentId: paymentId,
        razorpayOfferId: appliedOfferId,
        couponCode: couponCode,
        discountAmount: discountAmount,
        payableAmount: amount,
        usedCoins: usedCoins,
      );
    }

    if (success) {
      showCustomSnackbar(
        context: context,
        message: "Order placed successfully!",
        type: ToastType.success,
      );
      
      // Send Notification through Helper
      final createdOrderId = ref.read(currentOrderIdProvider);
      if (createdOrderId != null) {
        OrderHelper.sendOrderPlacedNotification(
          ref: ref,
          orderId: createdOrderId,
          paymentMethod: method,
        );
      }
      
      // Retrieve the generated Order ID
      final userId = FirebaseAuth.instance.currentUser?.uid ?? ref.read(userProvider)?.customerId;
      if (createdOrderId != null && userId != null) {
        final currentUserProfileName = ref.read(userProvider)?.name;
        // Trigger shiprocket after successful placing
        OrderService.createShiprocketOrder(
          orderId: createdOrderId,
          userId: userId,
          address: address,
          orderProducts: [orderProduct],
          paymentMethod: method,
          billingEmail: FirebaseAuth.instance.currentUser?.email ?? 'noreply@sadhana.com',
          userProfileName: currentUserProfileName,
        );
      }
      
      // Navigate to order status page or confirmation
      navigateToReplacement(context: context, screen: const OrderConfirmationPage());
    } else {
      showCustomSnackbar(
        context: context,
        message: "Failed to create order",
        type: ToastType.error,
      );
    }
  }

  @override
  void dispose() {
    super.dispose();
    _razorpay.clear();
    // super.dispose() not needed for StateNotifier in this version
  }
}

final paymentProvider =
    StateNotifierProvider<PaymentController, AsyncValue<String?>>(
      (ref) => PaymentController(),
    );
final paymentControllerProvider = Provider(
  (ref) => ref.read(paymentProvider.notifier),
);
