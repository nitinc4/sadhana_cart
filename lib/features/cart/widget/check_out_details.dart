import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/cart/cart_with_product.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';
import 'package:sadhana_cart/features/payment/view/coupon_page.dart';
import 'package:sadhana_cart/features/wallet/provider/wallet_provider.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class CheckOutDetails extends ConsumerWidget {
  final List<CartWithProduct> cartItems;
  final double shippingFee;
  final bool shippingFree;

  const CheckOutDetails({
    super.key,
    required this.cartItems,
    this.shippingFee = 0.0,
    this.shippingFree = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final totalAmount = cartItems.fold<double>(
      0.0,
      (sum, item) =>
          sum + ((item.product.offerprice ?? 0.0) * item.cart.quantity),
    );

    final useCoins = ref.watch(useCoinsProvider);
    final usedCoins = ref.watch(usedCoinsProvider);
    final walletAsync = ref.watch(walletProvider);

    final appliedOfferId = ref.watch(razorpayOfferIdProvider);
    final offers = ref.watch(allAvailableOffersProvider).valueOrNull ?? [];
    final appliedOffer = offers.cast<Offer?>().firstWhere(
      (o) => o?.id == appliedOfferId,
      orElse: () => null,
    );

    double discount = 0;
    if (appliedOffer != null && totalAmount >= appliedOffer.minOrderAmount) {
      if (appliedOffer.discountPercent > 0) {
        discount = (totalAmount * (appliedOffer.discountPercent / 100));
      } else {
        discount = appliedOffer.discountAmount;
      }
    }

    final finalAmount = (totalAmount - discount) - (useCoins ? usedCoins : 0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// HEADER
            Text(
              "Order Summary",
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 16),

            /// PRODUCT PRICE
            _row(
              context,
              "Product Price",
              "₹ ${totalAmount.toStringAsFixed(2)}",
            ),

            const SizedBox(height: 12),

            /// SHIPPING
            shippingFree && shippingFee > 0
                ? _freeShippingRow(context, shippingFee)
                : _row(
                    context,
                    AppLocalizations.of(context)!.shipping,
                    shippingFee > 0
                        ? "₹ ${shippingFee.toStringAsFixed(2)}"
                        : AppLocalizations.of(context)!.free,
                  ),

            /// COUPON SECTION
            const SizedBox(height: 18),
            Divider(height: 1, color: theme.dividerColor),
            const SizedBox(height: 18),

            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CouponPage(orderAmount: totalAmount),
                  ),
                ),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: appliedOffer != null
                        ? (theme.brightness == Brightness.dark
                              ? Colors.green.withOpacity(0.15)
                              : Colors.green.shade50)
                        : theme.colorScheme.primary.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: appliedOffer != null
                          ? (theme.brightness == Brightness.dark
                                ? Colors.green.withOpacity(0.3)
                                : Colors.green.shade200)
                          : theme.colorScheme.primary.withOpacity(0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        appliedOffer != null
                            ? Icons.check_circle_rounded
                            : Icons.confirmation_num_outlined,
                        color: appliedOffer != null
                            ? (theme.brightness == Brightness.dark
                                  ? Colors.greenAccent
                                  : Colors.green)
                            : theme.colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appliedOffer != null
                                  ? "Applied: ${appliedOffer.id}"
                                  : "Apply Coupon",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: appliedOffer != null
                                    ? (theme.brightness == Brightness.dark
                                          ? Colors.greenAccent
                                          : Colors.green.shade800)
                                    : theme.colorScheme.primary,
                              ),
                            ),
                            if (appliedOffer == null)
                              Text(
                                "Save more with available offers",
                                style: TextStyle(
                                  fontSize: 10,
                                  color: theme.colorScheme.primary.withOpacity(
                                    0.7,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (appliedOffer != null)
                        TextButton(
                          onPressed: () =>
                              ref.read(razorpayOfferIdProvider.notifier).state =
                                  null,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(50, 30),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            "REMOVE",
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      else
                        Icon(
                          Icons.chevron_right,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                    ],
                  ),
                ),
              ),
            ),

            if (appliedOffer != null && discount > 0) ...[
              const SizedBox(height: 12),
              _row(
                context,
                "Coupon Discount",
                "- ₹ ${discount.toStringAsFixed(2)}",
                valueColor: Colors.green,
              ),
            ],

            const SizedBox(height: 12),

            /// WALLET
            walletAsync.when(
              loading: () => const SizedBox(),
              error: (_, __) => const SizedBox(),
              data: (balance) {
                final currentSubtotal = totalAmount - discount;
                final maxWalletUsage = (currentSubtotal * 0.10).floor();
                final usableCoins = [
                  balance.toInt(),
                  currentSubtotal.toInt(),
                  maxWalletUsage,
                ].reduce((a, b) => a < b ? a : b);

                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.dark 
                           ? Colors.blue.withOpacity(0.1) 
                           : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.brightness == Brightness.dark 
                           ? Colors.blue.withOpacity(0.3) 
                           : Colors.blue.shade200,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.account_balance_wallet_outlined, color: Colors.blue.shade600, size: 24),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Wallet Balance",
                                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "Use up to $usableCoins coins",
                                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            "- ₹$usableCoins",
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.blue.shade700,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch(
                            value: useCoins,
                            activeColor: Colors.blue.shade600,
                            onChanged: usableCoins > 0 ? (v) {
                              ref.read(useCoinsProvider.notifier).state = v;
                              ref.read(usedCoinsProvider.notifier).state = v ? usableCoins : 0;
                            } : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 18),
            Divider(height: 1, color: theme.dividerColor),
            const SizedBox(height: 18),

            /// TOTAL
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark ? Colors.grey.shade900 : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context)!.subtotal,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "₹ ${(finalAmount < 0 ? 0 : finalAmount).toStringAsFixed(2)}",
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    String title,
    String value, {
    Color? valueColor,
  }) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: theme.textTheme.bodyMedium),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor ?? theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _freeShippingRow(BuildContext context, double shippingFee) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text("Shipping", style: theme.textTheme.bodyMedium),
        Row(
          children: [
            Text(
              "FREE",
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              "₹ ${shippingFee.toStringAsFixed(0)}",
              style: theme.textTheme.bodySmall?.copyWith(
                decoration: TextDecoration.lineThrough,
                color: theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
