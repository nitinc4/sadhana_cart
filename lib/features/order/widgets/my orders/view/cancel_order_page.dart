import 'dart:convert';
import 'dart:developer';
import 'package:animate_do/animate_do.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:sadhana_cart/core/common model/order/order_model.dart';
import 'package:sadhana_cart/core/common repo/order/order_notifier.dart';
import 'package:sadhana_cart/core/constants/constants.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/enums/order_status_enums.dart';
import 'package:sadhana_cart/core/widgets/custom_outline_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/order/widgets/my orders/view model/order_cancel_notifier.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

// ✅ STEP 2 — Import NotificationService
import 'package:sadhana_cart/core/service/notification_service.dart';

class CancelOrderPage extends ConsumerStatefulWidget {
  final int shippingId;
  final OrderModel order;

  const CancelOrderPage({
    super.key,
    required this.shippingId,
    required this.order,
  });

  @override
  ConsumerState<CancelOrderPage> createState() => _CancelOrderPageState();
}

class _CancelOrderPageState extends ConsumerState<CancelOrderPage> {
  final reasonController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  final List<String> cancelReasons = const [
    "Ordered by mistake",
    "Found cheaper elsewhere",
    "Delivery taking too long",
    "Need to change address/phone",
    "Change of mind",
    "Ordered wrong product",
    "Other",
  ];

  String? selectedReason;

  @override
  void dispose() {
    reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;

    final bool isCancelled =
        widget.order.orderStatus == OrderStatusEnums.cancelled.label;

    // Check if order is shipped (cannot cancel shipped orders)
    final shiprocketStatus = (widget.order.shiprocketStatus ?? '').toString().toLowerCase();
    final isShipped = shiprocketStatus.contains('shipped') ||
                     shiprocketStatus.contains('awaiting_shipment') ||
                     shiprocketStatus.contains('in_transit') ||
                     shiprocketStatus.contains('out_for_delivery');

    // If order is shipped, show a message and return button instead
    if (isShipped) {
      return Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: const Text(
            "Order Details",
            style: TextStyle(
              color: Color.fromARGB(255, 247, 246, 246),
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.local_shipping,
                size: 80,
                color: Colors.green,
              ),
              const SizedBox(height: 20),
              Text(
                "Order Shipped",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Your order has already been shipped and cannot be cancelled.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Color(0xFFFFB74D)),
                ),
                child: Text(
                  "You can return the product within 7 days of delivery if needed.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFFE65100),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Go Back"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          "Order Details",
          style: TextStyle(
            color: Color.fromARGB(255, 247, 246, 246),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [
              // image
              Consumer(
                builder: (context, ref, child) {
                  final images = widget.order.products.first.images ?? [];
                  if (images.length == 1) {
                    return SizedBox(
                      height: size.height * 0.30,
                      width: size.width,
                      child: Image.network(
                        images.first,
                        fit: BoxFit.fitHeight,
                      ),
                    );
                  }
                  return CarouselSlider(
                    items: images
                        .map(
                          (e) => SizedBox(
                        height: size.height * 0.30,
                        width: size.width,
                        child: Image.network(
                          e,
                          fit: BoxFit.fitHeight,
                        ),
                      ),
                    )
                        .toList(),
                    options: CarouselOptions(
                      height: size.height * 0.45,
                      autoPlay: true,
                      autoPlayInterval: const Duration(seconds: 4),
                      autoPlayAnimationDuration:
                      const Duration(milliseconds: 800),
                      enlargeCenterPage: true,
                      viewportFraction: 1,
                      enableInfiniteScroll: true,
                      pauseAutoPlayOnTouch: true,
                      scrollPhysics: const BouncingScrollPhysics(),
                      onPageChanged: (index, reason) {
                        ref.read(carouselController.notifier).state = index;
                      },
                    ),
                  );
                },
              ),

              // order details
              Text(
                widget.order.products.first.name ?? "",
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  const Text(
                    "Subtotal: ",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "${Constants.indianCurrency} ${widget.order.products.first.price?.toStringAsFixed(2) ?? "0.00"}",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Text(
                    "Quantity: ",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    widget.order.quantity.toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              // status + cancel UI
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isCancelled
                          ? Colors.red.shade50
                          : Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isCancelled
                            ? Colors.red.shade200
                            : Colors.green.shade200,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isCancelled ? Icons.cancel : Icons.check_circle,
                          size: 16,
                          color: isCancelled ? Colors.red : Colors.green,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isCancelled ? "Cancelled" : "Order Placed",
                          style: TextStyle(
                            color: isCancelled ? Colors.red : Colors.green,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isCancelled)
                    CustomOutlineButton(
                      onPressed: showAlert,
                      child: const Text(
                        "Cancel Order",
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),

              // reason dropdown + optional text field
              Form(
                key: formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      value: selectedReason,
                      decoration: const InputDecoration(
                        labelText: "Reason",
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      items: cancelReasons
                          .map(
                            (reason) => DropdownMenuItem(
                          value: reason,
                          child: Text(reason),
                        ),
                      )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedReason = value;
                        });
                      },
                      validator: (value) =>
                      value == null || value.isEmpty
                          ? "Please select a reason"
                          : null,
                    ),
                    const SizedBox(height: 10),
                    if (selectedReason == "Other")
                      CustomTextFormField(
                        controller: reasonController,
                        labelText: "Tell us more (optional)",
                        isShowBorder: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        maxLine: 3,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void showAlert() {
    showDialog(
      context: context,
      builder: (context) {
        return SlideInUp(
          duration: const Duration(milliseconds: 100),
          child: AlertDialog(
            backgroundColor: Colors.white,
            title: Text(AppLocalizations.of(context)!.cancelOrder),
            content: const Text(
              "Are you sure you want to cancel this order?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  "No",
                  style: TextStyle(color: Colors.black),
                ),
              ),
              Consumer(
                builder: (context, ref, child) {
                  return TextButton(
                    onPressed: () async {
                      final isValid = formKey.currentState!.validate();
                      if (!isValid) {
                        Navigator.pop(context); // close dialog
                        return;
                      }

                      final int? shiprocketOrderId =
                          widget.order.shiprocketOrderId;

                      String finalReason = selectedReason ?? "";
                      if (selectedReason == "Other" &&
                          reasonController.text.trim().isNotEmpty) {
                        finalReason =
                        "Other: ${reasonController.text.trim()}";
                      }

                      // ✅ MANUAL RECONCILE CASE (NO Shiprocket ID)
                      if (shiprocketOrderId == null) {
                        try {
                          showCustomSnackbar(
                            context: context,
                            message:
                            'Shiprocket ID missing — recording cancel request for manual reconciliation...',
                            type: ToastType.info,
                          );

                          final bool isSuccess = await ref
                              .read(orderCancelProvider.notifier)
                              .addCancelRequest(
                            shiprocketOrderId: null,
                            orderDocId: widget.order.orderId,
                            reason: finalReason,
                            needsReconcile: true,
                            shipmentId: widget.order.shipmentId,
                            shiprocketAttemptedResponse: {
                              'note':
                              'Shiprocket ID missing on client',
                              'orderDocId': widget.order.orderId,
                            },
                          );

                          if (!isSuccess) {
                            if (context.mounted) {
                              showCustomSnackbar(
                                context: context,
                                message:
                                'Failed to save cancel request. Please try again later.',
                                type: ToastType.error,
                              );
                              Navigator.pop(context);
                            }
                            return;
                          }

                          final bool changedOrderStatus = await ref
                              .read(orderCancelProvider.notifier)
                              .changeOrderStatus(
                            orderId: widget.order.orderId,
                            status:
                            OrderStatusEnums.cancelled.label,
                          );

                          if (!changedOrderStatus) {
                            if (context.mounted) {
                              showCustomSnackbar(
                                context: context,
                                message:
                                'Cancel request saved but failed to update order status locally. Please refresh.',
                                type: ToastType.info,
                              );
                              Navigator.pop(context);
                              return;
                            }
                          }

                          // Refund handled in backend; UI just no-op.
                          try {
                            if (_isOrderPaidOnline(widget.order)) {
                              // No duplicate refund here.
                            }
                          } catch (e) {
                            log(
                                'Refund to wallet failed (UI no-op): $e');
                          }

                          showCustomSnackbar(
                            context: context,
                            message:
                            "Cancel request recorded — team will reconcile with Shiprocket.",
                            type: ToastType.success,
                          );

                          // ✅ STEP 5 — Local notification for manual reconcile
                          await NotificationService
                              .sendLocalNotification(
                            title: "Cancellation Requested",
                            body:
                            "Your cancellation request for order #${widget.order.orderId} has been recorded.",
                            payload: "orders",
                          );

                          ref.invalidate(orderProvider);

                          Navigator.pop(context); // close dialog
                          Navigator.pop(this.context, true); // close page
                          return;
                        } catch (e) {
                          log(
                              'Error saving cancel request for missing Shiprocket ID: $e');
                          showCustomSnackbar(
                            context: context,
                            message:
                            'Failed to cancel order: ${e.toString()}',
                            type: ToastType.error,
                          );
                          Navigator.pop(context);
                        }
                        return;
                      }

                      // ✅ LIVE SHIPROCKET CANCELLATION
                      try {
                        showCustomSnackbar(
                          context: context,
                          message:
                          'Cancelling order with Shiprocket...',
                          type: ToastType.info,
                        );

                        final url = Uri.parse(
                          "https://cancelshipment-cij4erke6a-uc.a.run.app",
                        );

                        log("Calling cancelShipment at: $url");

                        final response = await http.post(
                          url,
                          headers: {"Content-Type": "application/json"},
                          body: jsonEncode({
                            "orderId": shiprocketOrderId,
                          }),
                        );

                        log("Shiprocket cancel HTTP response status: ${response.statusCode}");
                        log("Shiprocket cancel HTTP response body: ${response.body}");

                        final Map<String, dynamic> cancelRes;
                        try {
                          cancelRes = jsonDecode(response.body);
                        } catch (e) {
                          log('Error parsing response: $e');
                          showCustomSnackbar(
                            context: context,
                            message:
                            'Failed to parse server response.',
                            type: ToastType.error,
                          );
                          Navigator.pop(context);
                          return;
                        }

                        if (response.statusCode != 200) {
                          final errorMsg = cancelRes['message'] ??
                              cancelRes['error'] ??
                              'HTTP ${response.statusCode}';
                          showCustomSnackbar(
                            context: context,
                            message:
                            'Failed to cancel order: $errorMsg',
                            type: ToastType.error,
                          );
                          Navigator.pop(context);
                          return;
                        }

                        var apiSuccess = false;
                        final statusStr = (cancelRes['status'] ?? '')
                            .toString()
                            .toLowerCase();
                        final messageStr = (cancelRes['message'] ?? '')
                            .toString()
                            .toLowerCase();

                        if (statusStr.contains('success') ||
                            messageStr.contains('success') ||
                            messageStr.contains('cancel') ||
                            response.statusCode == 200) {
                          apiSuccess = true;
                        }

                        if (!apiSuccess && cancelRes['data'] is Map) {
                          final data = cancelRes['data']
                          as Map<String, dynamic>;
                          if ((data['status'] ?? '')
                              .toString()
                              .toLowerCase()
                              .contains('cancel')) {
                            apiSuccess = true;
                          }
                        }

                        if (!apiSuccess) {
                          showCustomSnackbar(
                            context: context,
                            message:
                            'Failed to cancel order: ${cancelRes['message'] ?? 'Unknown error'}',
                            type: ToastType.error,
                          );
                          Navigator.pop(context);
                          return;
                        }

                        final bool isSuccess = await ref
                            .read(orderCancelProvider.notifier)
                            .addCancelRequest(
                          shiprocketOrderId: shiprocketOrderId,
                          orderDocId: widget.order.orderId,
                          reason: finalReason,
                        );

                        if (!isSuccess) {
                          if (context.mounted) {
                            showCustomSnackbar(
                              context: context,
                              message:
                              'Failed to create cancel request. Please try again later.',
                              type: ToastType.error,
                            );
                            Navigator.pop(context);
                          }
                          return;
                        }

                        final bool changedOrderStatus = await ref
                            .read(orderCancelProvider.notifier)
                            .changeOrderStatus(
                          orderId: widget.order.orderId,
                          status:
                          OrderStatusEnums.cancelled.label,
                        );

                        if (!changedOrderStatus) {
                          if (context.mounted) {
                            showCustomSnackbar(
                              context: context,
                              message:
                              'Cancel request saved but failed to update order status locally. Please refresh.',
                              type: ToastType.info,
                            );
                            Navigator.pop(context);
                            return;
                          }
                        }

                        // 🔥 FINAL MODIFIED SUCCESS BLOCK
                        if (isSuccess &&
                            changedOrderStatus &&
                            context.mounted) {
                          // Refund handled in backend
                          try {
                            if (_isOrderPaidOnline(widget.order)) {
                              // No UI-side refund.
                            }
                          } catch (e) {
                            log(
                                'Refund to wallet failed (UI no-op): $e');
                          }

                          showCustomSnackbar(
                            context: context,
                            message:
                            "Order Cancelled Successfully",
                            type: ToastType.success,
                          );

                          // ✅ STEP 3 — Order cancelled notification
                          await NotificationService
                              .sendLocalNotification(
                            title: "Order Cancelled",
                            body:
                            "Your order #${widget.order.orderId} has been cancelled successfully.",
                            payload: "orders",
                          );

                          // ✅ STEP 4 — Refund notification if paid online
                          if (_isOrderPaidOnline(widget.order)) {
                            await NotificationService
                                .sendLocalNotification(
                              title: "Refund Initiated",
                              body:
                              "Refund for order #${widget.order.orderId} has been initiated to your wallet.",
                              payload: "wallet",
                            );
                          }

                          ref.invalidate(orderProvider);

                          Navigator.pop(context); // close dialog
                          Navigator.pop(this.context, true); // close page
                          return;
                        }
                      } catch (e) {
                        log('Error calling Shiprocket cancel: $e');
                        showCustomSnackbar(
                          context: context,
                          message:
                          'Failed to cancel order: ${e.toString()}',
                          type: ToastType.error,
                        );
                        Navigator.pop(context);
                      }
                    },
                    child: const Text(
                      "Yes",
                      style: TextStyle(color: Colors.red),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// Helper to decide whether an order was paid online (not COD/cash)
bool _isOrderPaidOnline(OrderModel order) {
  final paymentId = (order.paymentId ?? '').toString().trim();
  final paymentMethod =
  (order.paymentMethod ?? '').toString().toLowerCase();

  if (paymentMethod.contains('cod') ||
      paymentMethod.contains('cash')) return false;

  if (paymentId.isNotEmpty) return true;

  final knownOnline = [
    'upi',
    'razorpay',
    'paytm',
    'phonepe',
    'card',
    'netbanking',
    'online',
  ];
  for (final k in knownOnline) {
    if (paymentMethod.contains(k)) return true;
  }

  return false;
}
