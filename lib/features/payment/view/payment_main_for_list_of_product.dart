import 'dart:async';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:sadhana_cart/core/common model/cart/cart_model.dart';
import 'package:sadhana_cart/core/common model/order/order_model.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common model/product/size_variant.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/enums/payment_enum.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/common services/order/order_service.dart';
import 'package:sadhana_cart/features/wallet/provider/wallet_provider.dart';
import 'package:sadhana_cart/features/wallet/service/wallet_coin_service.dart';
import 'package:sadhana_cart/core/widgets/custom_check_box.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/payment/view/coupon_page.dart';
import 'package:sadhana_cart/features/payment/view/order_address.dart';
import 'package:sadhana_cart/features/payment/view/saved_address_page.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';
import 'package:sadhana_cart/features/payment/controller/payment_controller.dart';
import 'package:sadhana_cart/features/payment/widget/payment_option_tile.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/features/profile/widget/address/view model/address_notifier.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';
import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';
import 'package:sadhana_cart/core/common repo/cart/cart_notifier.dart';
import 'package:sadhana_cart/core/common repo/order/order_notifier.dart';
import 'package:sadhana_cart/features/order/view/order_confirmation_page.dart';
import 'package:sadhana_cart/features/profile/widget/address/widget/add_address_page.dart';

import 'package:sadhana_cart/core/helper/order_helper.dart';

class PaymentMainForListOfProduct extends ConsumerStatefulWidget {
  final List<ProductModel> products;
  final List<CartModel> cart;
  final double totalAmount;
  final SizeVariant? selectedSizeIndex;
  final double? shippingCharges;

  const PaymentMainForListOfProduct({
    super.key,
    required this.cart,
    required this.products,
    required this.totalAmount,
    this.selectedSizeIndex,
    required this.shippingCharges,
  });

  @override
  ConsumerState<PaymentMainForListOfProduct> createState() =>
      _PaymentMainPageState();
}

class _PaymentMainPageState extends ConsumerState<PaymentMainForListOfProduct> {
  String? _selectedMethod;
  bool _isLoading = false;
  int _processingStep = 0;
  final List<String> _steps = [
    "Confirming items...",
    "Validating stock...",
    "Securing payment...",
    "Almost there...",
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(addressprovider.notifier).updateAddress();
    });
  }

  double _calculateBaseTotal() {
    double total = 0;
    for (int i = 0; i < widget.products.length; i++) {
      final p = widget.products[i];
      final c = widget.cart[i];
      final price = (p.offerprice ?? 0) > 0 ? p.offerprice! : (p.price ?? 0);
      total += (price * c.quantity);
    }
    return total;
  }

  double _calculateTotal({bool forGateway = false}) {
    final baseTotal = _calculateBaseTotal();
    double currentTotal = baseTotal;

    // 1. Apply Offer discount
    final appliedOfferId = ref.read(razorpayOfferIdProvider);
    if (appliedOfferId != null) {
      final offers = ref.read(allAvailableOffersProvider).valueOrNull ?? [];
      final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedOfferId, orElse: () => null);
      if (offer != null) {
        final discount = offer.calculateDiscount(baseTotal);
        if ((!offer.isRazorpay || !forGateway) && discount > 0) {
          currentTotal -= discount;
        }
      }
    }

    // 2. Apply Wallet Coins discount
    final useCoins = ref.read(useCoinsProvider);
    if (useCoins) {
      final walletBalance = ref.read(walletProvider).value ?? 0;
      final maxAllowed = (currentTotal * 0.10).floor();
      final coinsToUse = [walletBalance, currentTotal.toInt(), maxAllowed].reduce((a, b) => a < b ? a : b);
      currentTotal -= coinsToUse;
    }

    // 3. Add Shipping
    currentTotal += (widget.shippingCharges ?? 0);

    return currentTotal < 0 ? 0 : currentTotal;
  }

  Future<void> _handlePayment() async {
    if (_isLoading) return;
    bool didRespond = false;

    setState(() {
      _isLoading = true;
      _processingStep = 0;
    });

    Timer.periodic(const Duration(seconds: 2), (t) {
      if (mounted && _isLoading) {
        setState(() => _processingStep = (t.tick) % _steps.length);
      } else {
        t.cancel();
      }
    });

    try {
      final firebaseUid = FirebaseAuth.instance.currentUser?.uid;
      final appUserId = ref.read(userProvider)?.customerId;
      if (firebaseUid == null && (appUserId == null || appUserId.isEmpty)) {
        showCustomSnackbar(
          context: context,
          message: 'Please sign in to place an order.',
          type: ToastType.info,
        );
        return;
      }

      if (widget.products.length != widget.cart.length) {
        showCustomSnackbar(
          context: context,
          message: 'Cart data mismatch. Please reopen the cart and try again.',
          type: ToastType.error,
        );
        return;
      }

      final initial = ref.read(addressprovider);
      final selectedIndex = ref.read(addressRadioButtonProvider);
      AddressModel? address = (initial.addresses.isNotEmpty && selectedIndex < initial.addresses.length)
          ? initial.addresses[selectedIndex]
          : (initial.addresses.isNotEmpty ? initial.addresses.first : null);

      if (address == null) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddAddressPage()),
        );

        await ref.read(addressprovider.notifier).updateAddress();
        final refreshed = ref.read(addressprovider);
        final newIndex = ref.read(addressRadioButtonProvider);
        address = (refreshed.addresses.isNotEmpty && newIndex < refreshed.addresses.length)
            ? refreshed.addresses[newIndex]
            : (refreshed.addresses.isNotEmpty ? refreshed.addresses.first : null);

        if (address == null) {
          showCustomSnackbar(
            context: context,
            message: AppLocalizations.of(context)!.pleaseAddAddressFirst,
            type: ToastType.info,
          );
          return;
        }
      }

      final AddressModel addr = address;

      final List<OrderProductModel> orderProducts = [];
      for (int i = 0; i < widget.products.length; i++) {
        final p = widget.products[i];
        final c = widget.cart[i];
        orderProducts.add(
          OrderProductModel(
            productid: p.productid,
            name: p.name,
            price: ((((p.offerprice ?? 0) > 0 ? p.offerprice : p.price) ?? 0).toDouble() * c.quantity),
            stock: p.stock ?? 0,
            quantity: c.quantity,
            sku: c.sizeVariant?.skuSuffix ?? p.basesku,
            sizevariants: [
              if (c.sizeVariant != null)
                SizeVariant(
                  size: c.sizeVariant!.size,
                  stock: c.quantity,
                  skuSuffix: c.sizeVariant!.skuSuffix,
                  color: c.sizeVariant!.color,
                ),
            ],
            images: p.images,
            pickup_location: p.pickup_location,
          ),
        );
      }

      final double productsTotal = _calculateBaseTotal();
      final double finalTotal = _calculateTotal();
      final double gatewayTotal = _calculateTotal(forGateway: true);
      final int usedCoins = ref.read(usedCoinsProvider);

      String? paymentId;
      if (_selectedMethod == PaymentEnum.online.label) {
        final paymentController = ref.read(paymentProvider.notifier);
        final user = ref.read(userProvider);

        paymentId = await paymentController.payAndWait(
          amount: gatewayTotal, // Pass gateway specific total
          contact: addr.phoneNumber.toString(),
          email: user?.email ?? 'demo@example.com',
          offerId: ref.read(razorpayOfferIdProvider),
        );

        if (paymentId == null) {
          showCustomSnackbar(
            context: context,
            message: 'Payment failed or cancelled.',
            type: ToastType.error,
          );
          return;
        }
      }

      bool created = false;

      Future<bool> attemptFallback(String? userIdFallback) async {
        if (userIdFallback == null) return false;

        try {
          final orderRef = FirebaseFirestore.instance
              .collection('users')
              .doc(userIdFallback)
              .collection('orders')
              .doc();

          final int cashbackCoins = (productsTotal * 0.01).floor();

          final fallbackOrder = {
            'orderId': orderRef.id,
            'userId': userIdFallback,
            'quantity': orderProducts.fold<int>(0, (s, e) => s + (e.quantity ?? 0)),
            'productsTotal': productsTotal,
            'payableAmount': finalTotal,
            'walletCoinsUsed': usedCoins,
            'cashbackCoinsAdded': cashbackCoins,
            'shippingCharges': widget.shippingCharges ?? 0,
            'address': "${addr.title}, ${addr.streetName}, ${addr.city}, ${addr.state}, ${addr.pinCode}",
            'phoneNumber': addr.phoneNumber ?? 0,
            'latitude': addr.lattitude,
            'longitude': addr.longitude,
            'orderStatus': 'pending',
            'orderDate': Timestamp.now(),
            'createdAt': Timestamp.now(),
            'products': orderProducts.map((p) => p.toMap()).toList(),
            'paymentMethod': _selectedMethod ?? PaymentEnum.cash.label,
            'paymentId': paymentId,
          };

          await orderRef.set(fallbackOrder);

          if (usedCoins > 0) {
            await WalletCoinService.deductCoins(
              userId: userIdFallback,
              coins: usedCoins,
              orderId: orderRef.id,
            );
          }

          if (cashbackCoins > 0) {
            await WalletCoinService.addCoins(
              userId: userIdFallback,
              coins: cashbackCoins,
              reason: "Order Cashback ${orderRef.id}",
              orderId: orderRef.id,
            );
          }

          ref.read(currentOrderIdProvider.notifier).state = orderRef.id;
          
          if (mounted) {
            final cartNotifier = ref.read(cartProvider.notifier);
            await cartNotifier.resetCart(cart: widget.cart);
            ref.read(usedCoinsProvider.notifier).state = 0;
            ref.read(useCoinsProvider.notifier).state = false;
            ref.invalidate(walletProvider);

            if (!didRespond && mounted) {
              didRespond = true;
              showCustomSnackbar(
                context: context,
                message: 'Order placed successfully!',
                type: ToastType.success,
              );
              OrderHelper.sendOrderPlacedNotification(ref: ref, orderId: orderRef.id, paymentMethod: _selectedMethod ?? PaymentEnum.cash.label);
              navigateToReplacement(context: context, screen: const OrderConfirmationPage());
            }
          }

          await _createShipmentForMultiProductOrder(
            createdOrderId: orderRef.id,
            userId: userIdFallback,
            address: addr,
            orderProducts: orderProducts,
          );

          return true;
        } catch (e) {
          log('Fallback order creation failed: $e');
          return false;
        }
      }

      final appliedOfferId = ref.read(razorpayOfferIdProvider);
      String? couponCode;
      double discountAmount = 0;
      
      if (appliedOfferId != null) {
        final offers = ref.read(allAvailableOffersProvider).valueOrNull ?? [];
        final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedOfferId, orElse: () => null);
        if (offer != null) {
          couponCode = offer.id;
          discountAmount = offer.discountPercent > 0 ? (productsTotal * (offer.discountPercent / 100)) : offer.discountAmount;
        }
      }

      try {
        created = await OrderService.addMultipleProductOrder(
          totalAmount: productsTotal,
          payableAmount: finalTotal,
          usedCoins: usedCoins,
          phoneNumber: addr.phoneNumber ?? 0,
          address: "${addr.title}, ${addr.streetName}, ${addr.city}, ${addr.state}, ${addr.pinCode}",
          latitude: addr.lattitude,
          longitude: addr.longitude,
          quantity: orderProducts.fold(0, (s, e) => s + (e.quantity ?? 0)),
          products: orderProducts,
          createdAt: Timestamp.now(),
          ref: ref,
          paymentMethod: _selectedMethod ?? PaymentEnum.cash.label,
          razorpayOfferId: appliedOfferId,
          couponCode: couponCode,
          discountAmount: discountAmount,
          shippingCharges: widget.shippingCharges ?? 0,
          paymentId: paymentId,
        );
      } catch (e) {
        final userIdFallback = ref.read(userProvider)?.customerId ?? FirebaseAuth.instance.currentUser?.uid;
        await attemptFallback(userIdFallback);
        return;
      }

      if (!created) {
        final userIdFallback = ref.read(userProvider)?.customerId ?? FirebaseAuth.instance.currentUser?.uid;
        await attemptFallback(userIdFallback);
        return;
      }

      final createdOrderId = ref.read(currentOrderIdProvider);
      final userId = ref.read(userProvider)?.customerId ?? FirebaseAuth.instance.currentUser?.uid;

      if (createdOrderId != null && userId != null) {
        await _waitForOrderDoc(createdOrderId, userId);
        final cartNotifier = ref.read(cartProvider.notifier);
        await cartNotifier.resetCart(cart: widget.cart);
        ref.read(usedCoinsProvider.notifier).state = 0;
        ref.read(useCoinsProvider.notifier).state = false;
        ref.invalidate(walletProvider);

        if (!didRespond && mounted) {
          didRespond = true;
          showCustomSnackbar(context: context, message: 'Order placed successfully!', type: ToastType.success);
          OrderHelper.sendOrderPlacedNotification(ref: ref, orderId: createdOrderId, paymentMethod: _selectedMethod ?? PaymentEnum.cash.label);
          navigateToReplacement(context: context, screen: const OrderConfirmationPage());
        }
        await _createShipmentForMultiProductOrder(
          createdOrderId: createdOrderId,
          userId: userId,
          address: addr,
          orderProducts: orderProducts,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _waitForOrderDoc(String orderId, String userId) async {
    final orderRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('orders')
        .doc(orderId);
    int retries = 0;
    while (retries < 10) {
      final doc = await orderRef.get();
      if (doc.exists) return;
      retries++;
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  Future<void> _createShipmentForMultiProductOrder({
    required String createdOrderId,
    required String userId,
    required dynamic address,
    required List<OrderProductModel> orderProducts,
  }) async {
    try {
      final billingEmail = ref.read(userProvider)?.email ?? '';
      final rawPhone = address.phoneNumber?.toString() ?? '';
      final cleanPhone = rawPhone.replaceAll(RegExp(r'[^0-9]'), '');

      if (cleanPhone.length < 10) throw Exception('Invalid phone number');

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
      int locationIndex = 1;

      final currentUserProfileName = ref.read(userProvider)?.name;

      for (var entry in groupedProducts.entries) {
        final loc = entry.key;
        final itemsInLoc = entry.value;

        // Prioritize updated User Profile Name, then fallback to address explicitly supplied name
        final rawName = (currentUserProfileName?.trim().isNotEmpty == true) ? currentUserProfileName!.trim() : 
                        (address.name?.trim().isNotEmpty == true) ? address.name!.trim() : 
                        ((address.title?.trim().isNotEmpty == true) ? address.title!.trim() : "Customer");
        
        final nameParts = rawName.split(' ');
        final firstName = nameParts.first;
        final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : "Order";

        final orderData = {
          "order_id": groupedProducts.length > 1 ? "$createdOrderId-$locationIndex" : createdOrderId,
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
          "order_items": itemsInLoc.map((p) => {
            "name": p.name ?? "Product",
            "sku": p.sku ?? p.productid ?? "unknown_sku",
            "units": p.quantity ?? 1,
            "selling_price": ((p.price ?? 0) / (p.quantity ?? 1)).toString(),
          }).toList(),
          "payment_method": _selectedMethod == PaymentEnum.cash.label ? "COD" : "Prepaid",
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
          log("Shiprocket multi-product general error: $e");
        }
        locationIndex++;
      }

      if (shiprocketResponses.isNotEmpty) {
        final mainRes = shiprocketResponses.first;
        await FirebaseFirestore.instance.collection('users').doc(userId).collection('orders').doc(createdOrderId).update({
          "shipmentId": mainRes["shipment_id"],
          "shiprocketOrderId": mainRes["order_id"],
          "shiprocketStatus": mainRes["status"],
          "shiprocketRawResponse": mainRes,
          "allShiprocketOrders": shiprocketResponses,
          "shiprocketAttempted": true,
        });
      }
    } catch (e) {
      log("Shiprocket multi-product error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(razorpayOfferIdProvider, (previous, next) {
      if (next != null) {
        final offers = ref.read(razorpayLiveOffersProvider).valueOrNull ?? [];
        final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == next, orElse: () => null);
        if (offer != null && offer.isBankOffer) {
          setState(() => _selectedMethod = PaymentEnum.online.label);
        }
      }
    });

    final theme = Theme.of(context);
    final addressState = ref.watch(addressprovider);
    final acceptedTerms = ref.watch(orderAcceptTerms);

    final baseTotal = _calculateBaseTotal();
    final payableTotal = _calculateTotal();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Review Order", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        elevation: 0,
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [BoxShadow(color: theme.shadowColor.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "₹ ${payableTotal.toStringAsFixed(2)}", 
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900, 
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Final Amount", 
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 180,
                child: _isLoading
                    ? Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FadeInUp(
                                key: ValueKey(_processingStep),
                                child: Text(
                                  _steps[_processingStep],
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : CustomElevatedButton(
                        onPressed: () {
                          if (addressState.addresses.isEmpty) {
                            showCustomSnackbar(context: context, message: 'Please add an address first', type: ToastType.info);
                            return;
                          }
                          if (_selectedMethod == null) {
                            showCustomSnackbar(context: context, message: 'Please select a payment method', type: ToastType.info);
                            return;
                          }
                          if (!acceptedTerms) {
                            showCustomSnackbar(context: context, message: 'Please accept Terms & Conditions', type: ToastType.info);
                            return;
                          }
                          _handlePayment();
                        },
                        child: Text(
                          "Place Order",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onPrimary,
                            fontSize: 16,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Deliver to:",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => SavedAddressPage()),
                            );
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            backgroundColor: theme.brightness == Brightness.dark ? Colors.blue.withOpacity(0.1) : Colors.blue.shade50,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          ),
                          child: Text(
                            "CHANGE",
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const OrderAddress(),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(child: _buildSectionHeader(theme, "Item Review (${widget.products.length} Items)", Icons.shopping_bag_outlined)),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildProductItem(theme, widget.products[index], widget.cart[index]),
                childCount: widget.products.length,
              ),
            ),

            SliverToBoxAdapter(
              child: _buildOfferSection(theme, baseTotal),
            ),

            SliverToBoxAdapter(child: _buildSectionHeader(theme, "Payment Method", Icons.payment_outlined)),
            SliverToBoxAdapter(child: _buildPaymentOptions(theme)),

            SliverToBoxAdapter(child: _buildSectionHeader(theme, "Price Details", Icons.description_outlined)),
            SliverToBoxAdapter(child: _buildPriceBreakup(theme, baseTotal, payableTotal)),

            SliverToBoxAdapter(child: _buildTerms(theme, acceptedTerms)),
                const SliverToBoxAdapter(child: SizedBox(height: 40)),
              ],
            ),
          ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title, IconData icon, {String? action, VoidCallback? onActionTap}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.blueGrey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onActionTap,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(50, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                action,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOfferSection(ThemeData theme, double baseTotal) {
    final appliedOfferId = ref.watch(razorpayOfferIdProvider);
    final offers = ref.watch(allAvailableOffersProvider).valueOrNull ?? [];
    final appliedOffer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedOfferId, orElse: () => null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader(theme, "Offers & Benefits", Icons.redeem),
        _buildWalletToggle(theme),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
          ),
          child: Column(
            children: [
              if (appliedOfferId == null)
                ListTile(
                  onTap: () => _navigateToCoupons(baseTotal),
                  leading: Icon(Icons.confirmation_num_outlined, color: theme.colorScheme.primary),
                  title: const Text("Apply Coupon", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  subtitle: const Text("Check available offers and coupons", style: TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right),
                )
              else
                Container(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.brightness == Brightness.dark ? Colors.green.withOpacity(0.15) : Colors.green.shade50,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.check, color: Colors.green, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appliedOffer?.title ?? appliedOfferId,
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                            ),
                             Text(
                              "Coupon applied successfully",
                              style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withOpacity(0.5)),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          ref.read(razorpayOfferIdProvider.notifier).state = null;
                        },
                        child: const Text("REMOVE", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _navigateToCoupons(double baseTotal) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => CouponPage(orderAmount: baseTotal)));
  }

  Widget _buildProductItem(ThemeData theme, ProductModel product, CartModel cartItem) {
    final price = (product.offerprice ?? 0) > 0 ? product.offerprice! : (product.price ?? 0);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: theme.colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: theme.dividerColor.withOpacity(0.1))),
      child: Row(
        children: [
          Container(
            height: 70, width: 55,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: theme.colorScheme.onSurface.withOpacity(0.05)),
            child: (product.images?.isNotEmpty ?? false) ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(product.images![0], fit: BoxFit.cover)) : Icon(Icons.shopping_bag, color: theme.colorScheme.onSurface.withOpacity(0.3)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name ?? "Product", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: theme.colorScheme.onSurface), maxLines: 1, overflow: TextOverflow.ellipsis),
                if (cartItem.sizeVariant != null)
                   Text("Size: ${cartItem.sizeVariant!.size}", style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6))),
                Text("Qty: ${cartItem.quantity}", style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6))),
                Text("₹ ${price.toStringAsFixed(2)}", style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w900, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletToggle(ThemeData theme) {
    final walletAsync = ref.read(walletProvider);
    final walletBalance = walletAsync.value ?? 0;
    if (walletBalance <= 0) return const SizedBox.shrink();

    final useCoins = ref.watch(useCoinsProvider);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
          color: useCoins 
              ? (theme.brightness == Brightness.dark ? theme.colorScheme.primary.withOpacity(0.15) : theme.colorScheme.primary.withOpacity(0.05)) 
              : theme.colorScheme.surface, 
          borderRadius: BorderRadius.circular(12), 
          border: Border.all(color: useCoins ? theme.colorScheme.primary : theme.dividerColor.withOpacity(0.1))),
      child: Row(
        children: [
          Icon(Icons.stars, color: useCoins ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.4)),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Use Wallet Coins", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: theme.colorScheme.onSurface)),
              Text("$walletBalance coins available", style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withOpacity(0.6))),
            ],
          )),
          Switch(
            value: useCoins,
            onChanged: (val) {
              ref.read(useCoinsProvider.notifier).state = val;
              if (val) {
                final baseTotal = _calculateBaseTotal();
                final maxAllowed = (baseTotal * 0.10).floor();
                ref.read(usedCoinsProvider.notifier).state = walletBalance > maxAllowed ? maxAllowed : walletBalance;
              } else {
                ref.read(usedCoinsProvider.notifier).state = 0;
              }
            },
            activeColor: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentOptions(ThemeData theme) {
    final appliedId = ref.watch(razorpayOfferIdProvider);
    final offers = ref.watch(allAvailableOffersProvider).valueOrNull ?? [];
    final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedId, orElse: () => null);
    final isRazorpayOffer = offer?.isRazorpay ?? false;

    // Auto-switch to Online if Razorpay offer is applied
    if (isRazorpayOffer && _selectedMethod == PaymentEnum.cash.label) {
      Future.microtask(() => setState(() => _selectedMethod = PaymentEnum.online.label));
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          if (!isRazorpayOffer) ...[
            PaymentOptionTile(
              title: "Cash On Delivery", 
              description: "Pay at delivery", 
              price: "₹${_calculateTotal().toStringAsFixed(2)}",
              selected: _selectedMethod == PaymentEnum.cash.label,
              onTap: () => setState(() => _selectedMethod = PaymentEnum.cash.label),
            ),
            const SizedBox(height: 12),
          ],
          PaymentOptionTile(
            title: "Online Payment", 
            description: "UPI, Cards, etc.", 
            price: "₹${_calculateTotal().toStringAsFixed(2)}",
            selected: _selectedMethod == PaymentEnum.online.label,
            onTap: () => setState(() => _selectedMethod = PaymentEnum.online.label),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceBreakup(ThemeData theme, double base, double payable) {
    final usedCoins = ref.watch(usedCoinsProvider);
    final appliedOfferId = ref.watch(razorpayOfferIdProvider);
    double offerDiscount = 0;
    String? offerTitle;
    if (appliedOfferId != null) {
      final offers = ref.read(allAvailableOffersProvider).valueOrNull ?? [];
      final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedOfferId, orElse: () => null);
      if (offer != null) {
        offerTitle = offer.title;
        offerDiscount = offer.calculateDiscount(base);
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: theme.colorScheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: theme.dividerColor.withOpacity(0.1))),
      child: Column(
        children: [
          _priceRow(theme, "Items Total", "₹ ${base.toStringAsFixed(2)}"),
          if (offerDiscount > 0) _priceRow(theme, "Coupon Discount ($offerTitle)", "- ₹ ${offerDiscount.toStringAsFixed(2)}", isDiscount: true),
          if (usedCoins > 0) _priceRow(theme, "Wallet Usage", "- ₹ ${usedCoins.toStringAsFixed(2)}", isDiscount: true),
          _priceRow(theme, "Delivery Fee", "₹ ${(widget.shippingCharges ?? 0).toStringAsFixed(2)}", isFree: (widget.shippingCharges ?? 0) == 0),
          const Divider(height: 24),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text("Order Total", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: theme.colorScheme.onSurface)),
            Text("₹ ${payable.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: theme.colorScheme.primary)),
          ]),
          if (base + (widget.shippingCharges ?? 0) > payable) ...[
            const SizedBox(height: 12),
             Container(
              width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark ? Colors.green.withOpacity(0.15) : Colors.green.shade50, 
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text("🎉 Total Savings: ₹ ${(base + (widget.shippingCharges ?? 0) - payable).toStringAsFixed(2)}", textAlign: TextAlign.center, style: TextStyle(color: theme.brightness == Brightness.dark ? Colors.greenAccent : Colors.green.shade800, fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _priceRow(ThemeData theme, String label, String value, {bool isDiscount = false, bool isFree = false}) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.6), fontSize: 13)),
      Text(isFree ? "FREE" : value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDiscount || isFree ? Colors.green : theme.colorScheme.onSurface)),
    ]));
  }

  Widget _buildTerms(ThemeData theme, bool accepted) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: 24, width: 24, child: CustomCheckBox(value: accepted, onChanged: (v) => ref.read(orderAcceptTerms.notifier).state = v!)),
        const SizedBox(width: 12),
        Expanded(child: Text("I agree to the Terms and Conditions", style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withOpacity(0.6)))),
      ]),
    );
  }
}
