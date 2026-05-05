import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/common model/order/order_model.dart';
import 'package:sadhana_cart/core/enums/order_status_enums.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/features/order/widgets/my orders/view/order_tracking_page.dart';
import 'package:sadhana_cart/features/order/widgets/my orders/widget/order_product_carousel_slider.dart';
import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';

// Use the centralized NotificationService instead of local plugin instances
import 'package:sadhana_cart/core/service/notification_service.dart';

import 'package:sadhana_cart/core/helper/numeric_parser.dart';
import 'product_return_page.dart';

class OrderDetailsPage extends ConsumerStatefulWidget {
  final OrderModel order;

  const OrderDetailsPage({
    super.key,
    required this.order,
  });

  @override
  ConsumerState<OrderDetailsPage> createState() =>
      _OrderDetailsPageState();
}

class _OrderDetailsPageState
    extends ConsumerState<OrderDetailsPage> {
  late OrderModel order;
  bool isLoading = true;
  String formattedDate = "--";

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _orderSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _returnSub;

  // ==============================
  // INIT
  // ==============================
  @override
  void initState() {
    super.initState();
    order = widget.order;

    _formatDate();

    _initializeListeners();
  }

  void _formatDate() {
    try {
      formattedDate = DateFormat(
        'dd MMM yyyy, hh:mm a',
      ).format(order.orderDate.toDate());
    } catch (_) {
      formattedDate = "--";
    }
  }

  // ==============================
  // FIRESTORE LISTENERS
  // ==============================
  void _initializeListeners() {
    final firebaseUid =
        FirebaseAuth.instance.currentUser?.uid;
    final appCustomerId =
        ref.read(userProvider)?.customerId;
    final userId = firebaseUid ?? appCustomerId;

    if (userId == null) {
      setState(() => isLoading = false);
      return;
    }

    // Listen to order changes
    _orderSub = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('orders')
        .doc(order.orderId)
        .snapshots()
        .listen((doc) {
      if (!doc.exists) return;
      final data = doc.data();
      if (data == null) return;

      if (!mounted) return;

      setState(() {
        order = OrderModel.fromMap(data);
      });
    });

    // Listen to return status changes (SAFE VERSION)
    _returnSub = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('return_requests')
        .snapshots()
        .listen((snapshot) async {
      for (final change in snapshot.docChanges) {
        if (change.type != DocumentChangeType.modified) {
          continue;
        }

        final data = change.doc.data();
        if (data == null) continue;

        final newStatus =
            data['status']?.toString();
        final oldStatus =
            change.oldIndex != -1
                ? snapshot.docs[change.oldIndex]
                    .data()['status']
                : null;

        if (newStatus == 'refund_completed' &&
            oldStatus != 'refund_completed') {
          final refundType =
              data['refundType'] ?? 'wallet';
          final amount =
              data['refundAmount'] ?? 0;
          final coins =
              data['coinsToRefund'] ?? 0;

          if (refundType == 'wallet') {
            await NotificationService.sendLocalNotification(
              title: "Refund Completed",
              body: "₹$amount refunded as $coins wallet coins",
              payload: 'wallet',
            );
          } else {
            await NotificationService.sendLocalNotification(
              title: "Refund Processed",
              body: "₹$amount refunded to your bank account",
              payload: 'orders',
            );
          }

          await _reloadOrderFromFirestore();
        }
      }
    });

    setState(() => isLoading = false);
  }

  // ==============================
  // RELOAD ORDER
  // ==============================
  Future<void> _reloadOrderFromFirestore() async {
    final firebaseUid =
        FirebaseAuth.instance.currentUser?.uid;
    final appCustomerId =
        ref.read(userProvider)?.customerId;
    final userId = firebaseUid ?? appCustomerId;

    if (userId == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('orders')
        .doc(order.orderId)
        .get();

    if (!doc.exists) return;

    if (!mounted) return;

    setState(() {
      order = OrderModel.fromMap(doc.data()!);
    });
  }

  // ==============================
  // RETURN ELIGIBILITY
  // ==============================
  bool _isReturnEligible(
      OrderProductModel product) {
    final orderStatus =
        order.orderStatus ?? 'Pending';

    // Allow returns for delivered orders OR shipped orders (not pending/processing)
    final isDeliveredOrShipped =
      orderStatus == OrderStatusEnums.delivered.label ||
      orderStatus == OrderStatusEnums.shipped.label;

    if (!isDeliveredOrShipped) {
      return false;
    }

    final returnStatus =
        product.returnStatus ?? "none";

    if (returnStatus != "none") {
      return false;
    }

    final diffDays = DateTime.now()
        .difference(order.orderDate.toDate())
        .inDays;

    return diffDays <= 7;
  }

  String _returnStatusText(
      OrderProductModel product) {
    switch (product.returnStatus) {
      case "return_requested":
        return "Return requested, awaiting approval";
      case "refund_approved":
        return "Return approved, processing refund";
      case "pickup_scheduled":
        return "Pickup scheduled";
      case "picked_up":
        return "Item picked up, refund in progress";
      case "refund_completed":
        return "Refund completed";
      case "return_rejected":
        return "Return rejected";
      default:
        return "";
    }
  }

  @override
  void dispose() {
    _orderSub?.cancel();
    _returnSub?.cancel();
    super.dispose();
  }

  // ==============================
  // BUILD
  // ==============================
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final size = MediaQuery.of(context).size;

    final orderStatus =
        order.orderStatus ?? 'Pending';

    final image = OrderStatusEnums.values
        .firstWhere(
          (e) => e.label == orderStatus,
      orElse: () =>
      OrderStatusEnums.pending,
    )
        .image;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Order Details"),
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: Loader())
          : SingleChildScrollView(
        padding:
        const EdgeInsets.all(16),
        child: Column(
          children: [
            // STATUS CARD
            Container(
              padding:
              const EdgeInsets.all(
                  16),
              decoration:
              BoxDecoration(
                borderRadius:
                BorderRadius
                    .circular(12),
                color: AppColor
                    .primaryColor,
              ),
              child: Row(
                mainAxisAlignment:
                MainAxisAlignment
                    .spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      "Your order is: $orderStatus",
                      style: TextStyle(
                        color: cs
                            .onPrimary,
                        fontWeight:
                        FontWeight
                            .bold,
                      ),
                    ),
                  ),
                  Image.asset(
                    image,
                    height:
                    size.height *
                        0.1,
                  )
                ],
              ),
            ),

            const SizedBox(
                height: 20),

            const SizedBox(height: 20),
            // PRODUCTS
            Column(
              children: order.products.map((product) => _productCard(product)).toList(),
            ),
            const SizedBox(height: 20),
            // PRICE SUMMARY
            _buildPriceSummary(theme),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPriceSummary(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Price Summary", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          _summaryRow("Product Total", "₹${order.totalAmount.toStringAsFixed(2)}"),
          if ((order.discountAmount ?? 0) > 0)
            _summaryRow("Coupon Discount (${order.couponCode ?? 'Offer'})", "- ₹${order.discountAmount!.toStringAsFixed(2)}", isDiscount: true),
          if ((order.usedCoins ?? 0) > 0)
            _summaryRow("Wallet Discount", "- ₹${order.usedCoins!.toStringAsFixed(2)}", isDiscount: true),
          if (order.shippingCharges != null && order.shippingCharges! > 0)
            _summaryRow("Shipping Charges", "₹${order.shippingCharges!.toStringAsFixed(2)}")
          else
            _summaryRow("Shipping", "FREE", isFree: true),
          const Divider(height: 24),
          _summaryRow(
            "Final Amount", 
            "₹${(order.payableAmount ?? _calculateFinalAmount()).toStringAsFixed(2)}", 
            isTotal: true,
            valueColor: AppColor.primaryColor,
          ),
          if (order.paymentMethod != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text("Paid via: ${order.paymentMethod}", style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontStyle: FontStyle.italic)),
            ),
        ],
      ),
    );
  }

  double _calculateFinalAmount() {
    double total = order.totalAmount;
    if (order.discountAmount != null) total -= order.discountAmount!;
    if (order.shippingCharges != null) total += order.shippingCharges!;
    return total < 0 ? 0 : total;
  }

  Widget _summaryRow(String label, String value, {bool isDiscount = false, bool isFree = false, bool isTotal = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: isTotal ? 16 : 14, fontWeight: isTotal ? FontWeight.bold : FontWeight.normal, color: isTotal ? Colors.black : Colors.grey.shade700)),
          Text(
            value, 
            style: TextStyle(
              fontSize: isTotal ? 16 : 14, 
              fontWeight: FontWeight.bold, 
              color: valueColor ?? (isDiscount || isFree ? Colors.green : Colors.black)
            )
          ),
        ],
      ),
    );
  }

  Widget _productCard(
      OrderProductModel product) {
    final _ =
        Theme.of(context).colorScheme;

    final canReturn =
    _isReturnEligible(product);

    final returnStatus =
        product.returnStatus ?? "none";

    final returnInfo =
        product.returnInfo ?? {};

    final refundMethod =
        returnInfo['refundType'] ??
            "wallet";

    final refundAmount = NumericParser.parseDouble(returnInfo['refundAmount']);
    final coins = NumericParser.parseDouble(returnInfo['coinsToRefund']);

    return Card(
      margin:
      const EdgeInsets.symmetric(
          vertical: 10),
      shape:
      RoundedRectangleBorder(
        borderRadius:
        BorderRadius.circular(
            12),
      ),
      child: Padding(
        padding:
        const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment
              .start,
          children: [
            OrderProductCarousel(
                product: product),

            const SizedBox(height: 12),

            Text(
              product.name ?? "",
              style: TextStyle(
                  fontWeight:
                  FontWeight.bold,
                  fontSize: 16),
            ),

            const SizedBox(height: 6),

            Text(
                "₹${(product.price ?? 0).toStringAsFixed(2)}"),

            const SizedBox(height: 12),

            if (returnStatus !=
                "none")
              Column(
                crossAxisAlignment:
                CrossAxisAlignment
                    .start,
                children: [
                  Container(
                    padding:
                    const EdgeInsets
                        .symmetric(
                        horizontal:
                        10,
                        vertical:
                        6),
                    decoration:
                    BoxDecoration(
                      color: returnStatus ==
                          "refund_completed"
                          ? Colors.green
                          .withOpacity(
                          0.1)
                          : Colors.orange
                          .withOpacity(
                          0.1),
                      borderRadius:
                      BorderRadius
                          .circular(
                          20),
                    ),
                    child: Text(
                      _returnStatusText(
                          product),
                      style:
                      TextStyle(
                        fontSize: 12,
                        fontWeight:
                        FontWeight
                            .w600,
                        color: returnStatus ==
                            "refund_completed"
                            ? Colors.green
                            : Colors.orange,
                      ),
                    ),
                  ),
                  const SizedBox(
                      height: 8),
                  Text(
                      "Refund Method: ${refundMethod == "wallet" ? "Wallet" : "Bank"}"),
                  if (refundMethod ==
                      "wallet")
                    Text(
                        "Wallet Coins: ${coins.toStringAsFixed(0)}"),
                  Text(
                      "Refund Amount: ₹${refundAmount.toStringAsFixed(2)}"),
                ],
              ),

            const SizedBox(height: 12),

            Row(
              mainAxisAlignment:
              MainAxisAlignment
                  .spaceBetween,
              children: [
                OutlinedButton(
                  onPressed: () =>
                      navigateTo(
                        context: context,
                        screen:
                        OrderTrackingPage(
                            order:
                            order),
                      ),
                  child:
                  const Text(
                      "Track"),
                ),
                if (canReturn)
                  ElevatedButton(
                    onPressed:
                        () async {
                      final res =
                      await navigateTo<
                          bool>(
                        context:
                        context,
                        screen:
                        ProductReturnPage(
                          order:
                          order,
                          product:
                          product,
                        ),
                      );

                      if (res ==
                          true) {
                        await _reloadOrderFromFirestore();
                      }
                    },
                    style: ElevatedButton
                        .styleFrom(
                      backgroundColor:
                      Colors.red,
                    ),
                    child: const Text(
                        "Return"),
                  )
              ],
            )
          ],
        ),
      ),
    );
  }

  // Helper to decide whether an order was paid online (not COD/cash)

}
