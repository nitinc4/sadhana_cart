import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common repo/order/order_notifier.dart';
import 'package:sadhana_cart/core/constants/constants.dart';
import 'package:sadhana_cart/core/enums/order_status_enums.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/widgets/custom_outline_button.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/order/widgets/my orders/view/cancel_order_page.dart';
import 'package:sadhana_cart/features/order/widgets/my orders/view/order_details_page.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class CustomOrdersListTile extends ConsumerStatefulWidget {
  const CustomOrdersListTile({super.key});

  @override
  ConsumerState<CustomOrdersListTile> createState() =>
      _CustomOrdersListTileState();
}

class _CustomOrdersListTileState
    extends ConsumerState<CustomOrdersListTile> {
  String? _lastSeenOrderId;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(orderProvider.notifier).fetchCustomOrderDetails();
    });
  }

  @override
  Widget build(BuildContext context) {
    final orderState = ref.watch(orderProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final currentOrderId = ref.watch(currentOrderIdProvider);
    if (currentOrderId != null &&
        currentOrderId != _lastSeenOrderId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(orderProvider.notifier).fetchCustomOrderDetails();
        _lastSeenOrderId = currentOrderId;
      });
    }

    if (orderState.isLoading) {
      return const Center(child: Loader());
    }

    if (orderState.error != null) {
      return Center(
        child: Text(
          "${AppLocalizations.of(context)!.error}${orderState.error}",
          style: TextStyle(color: cs.error),
        ),
      );
    }

    if (orderState.orders.isEmpty) {
      return Center(
        child: Text(
          "No orders found",
          style: theme.textTheme.titleMedium,
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: orderState.orders.length,
      itemBuilder: (context, index) {
        final order = orderState.orders[index];
        final isCancelled =
            order.orderStatus == OrderStatusEnums.cancelled.label;

        String createdAtText = "--";
        try {
          createdAtText =
              order.createdAt.toDate().toString().split(" ").first;
        } catch (_) {}

        final bool isDelivered = order.orderStatus == OrderStatusEnums.delivered.label;

        // Check if order is shipped (cannot be cancelled after shipping)
        final shiprocketStatus = (order.shiprocketStatus ?? '').toString().toLowerCase();
        final isShipped = shiprocketStatus.contains('shipped') ||
                         shiprocketStatus.contains('awaiting_shipment') ||
                         shiprocketStatus.contains('in_transit') ||
                         shiprocketStatus.contains('out_for_delivery');

        return Card(
          margin:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          elevation: 2,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [

                /// ORDER HEADER
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: order.orderId),
                          );
                          showCustomSnackbar(
                            context: context,
                            message: "Copied to clipboard",
                            type: ToastType.success,
                          );
                        },
                        child: Text(
                          "Order #${order.orderId}",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: cs.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      createdAtText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                /// PRODUCT INFO
                Row(
                  children: [
                    ClipRRect(
                      borderRadius:
                      BorderRadius.circular(12),
                      child: SizedBox(
                        width: 70,
                        height: 70,
                        child: order.products.isNotEmpty &&
                            (order.products.first.images
                                ?.isNotEmpty ??
                                false)
                            ? CachedNetworkImage(
                          imageUrl: order.products
                              .first.images!.first,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(child: Loader(size: 18)),
                          errorWidget:
                              (context, url, error) =>
                              Icon(
                                Icons.error,
                                color: cs.error,
                              ),
                        )
                            : Container(
                          color: cs.surfaceVariant,
                          child: Icon(
                            Icons.image_not_supported,
                            color:
                            cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        order.products.first.name ??
                            "Product",
                        maxLines: 2,
                        overflow:
                        TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(
                          fontWeight:
                          FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                /// QUANTITY + PRICE
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Qty: ${order.quantity}",
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      "${Constants.indianCurrency} ${(order.totalAmount).toStringAsFixed(2)}",
                      style: theme.textTheme.titleMedium
                          ?.copyWith(
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                /// STATUS CHIP
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6),
                  decoration: BoxDecoration(
                    color: isCancelled
                        ? cs.errorContainer
                        : isShipped
                        ? Color(0xFFE8F5E9) // Light green for shipped
                        : cs.primaryContainer,
                    borderRadius:
                    BorderRadius.circular(30),
                  ),
                  child: Text(
                    isCancelled
                        ? "Cancelled"
                        : isShipped
                        ? "Shipped"
                        : "Order Placed",
                    style: TextStyle(
                      color: isCancelled
                          ? cs.onErrorContainer
                          : isShipped
                          ? Color(0xFF2E7D32) // Dark green for shipped
                          : cs.onPrimaryContainer,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                /// ACTION BUTTONS
                Row(
                  children: [
                    // Hide Cancel when order is cancelled, delivered, or shipped
                    if (!isCancelled && !isDelivered && !isShipped)
                      Expanded(
                        child: CustomOutlineButton(
                          onPressed: () async {
                            final result =
                            await Navigator.push<
                                bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    CancelOrderPage(
                                      shippingId:
                                      order.shipmentId ??
                                          0,
                                      order: order,
                                    ),
                              ),
                            );

                            if (result == true) {
                              ref
                                  .read(orderProvider
                                  .notifier)
                                  .fetchCustomOrderDetails();
                            }
                          },
                          child: const Text(
                            "Cancel",
                          ),
                        ),
                      ),
                    if (!isCancelled && !isDelivered && !isShipped)
                      const SizedBox(width: 10),
                    Expanded(
                      child: CustomOutlineButton(
                        onPressed: () {
                          navigateTo(
                            context: context,
                            screen:
                            OrderDetailsPage(
                                order: order),
                          );
                        },
                        child: const Text(
                          "Details",
                        ),
                      ),
                    ),
                  ],
                ),

                // Message for shipped orders
                if (isShipped)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 12,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Color(0xFFFFF3E0), // Light orange
                        borderRadius:
                        BorderRadius.circular(8),
                        border: Border.all(
                          color:
                          Color(0xFFFFB74D), // Orange
                          width: 1,
                        ),
                      ),
                      child: Text(
                        "Your order has shipped. You can now return the product instead of cancelling.",
                        style: TextStyle(
                          color: Color(0xFFE65100), // Dark orange
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
