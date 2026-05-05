import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';

class CouponPage extends ConsumerStatefulWidget {
  final double orderAmount;
  const CouponPage({super.key, required this.orderAmount});

  @override
  ConsumerState<CouponPage> createState() => _CouponPageState();
}

class _CouponPageState extends ConsumerState<CouponPage> {
  final _couponController = TextEditingController();

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  void _applyManualCoupon(String code) {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) return;

    final offersAsync = ref.read(allAvailableOffersProvider);
    final offers = offersAsync.valueOrNull ?? [];
    final match = offers.cast<Offer?>().firstWhere(
      (o) => o?.id.toUpperCase() == cleanCode,
      orElse: () => null,
    );

    if (match != null) {
      if (widget.orderAmount >= match.minOrderAmount) {
        _finishApplication(match.id);
      } else {
        showCustomSnackbar(
          context: context,
          message: "Minimum amount ₹${match.minOrderAmount} required",
          type: ToastType.error,
        );
      }
    } else {
      showCustomSnackbar(context: context, message: "Invalid Coupon Code", type: ToastType.error);
    }
  }

  void _finishApplication(String offerId) {
    ref.read(razorpayOfferIdProvider.notifier).state = offerId;
    Navigator.pop(context);
    showCustomSnackbar(context: context, message: "Coupon applied successfully!", type: ToastType.success);
  }

  @override
  Widget build(BuildContext context) {
    final offersAsync = ref.watch(allAvailableOffersProvider);

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Coupons", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: theme.colorScheme.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Enter Coupon Code", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: theme.colorScheme.onSurface.withOpacity(0.6))),
                const SizedBox(height: 12),
                CustomTextFormField(
                  controller: _couponController,
                  labelText: "Enter coupon code",
                  hintText: "Enter coupon code",
                  isShowBorder: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  suffixIcon: TextButton(
                    onPressed: () => _applyManualCoupon(_couponController.text),
                    child: const Text("APPLY", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: offersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Center(child: Text("Error loading offers: $e")),
              data: (offers) {
                if (offers.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.confirmation_num_outlined, size: 64, color: theme.colorScheme.onSurface.withOpacity(0.2)),
                        const SizedBox(height: 16),
                        Text("No coupons available right now", style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7), fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text("Keep checking for upcoming deals!", style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.4), fontSize: 12)),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  itemCount: offers.length,
                  itemBuilder: (context, index) {
                    final offer = offers[index];
                    final isApplicable = widget.orderAmount >= offer.minOrderAmount;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: theme.brightness == Brightness.dark ? Colors.green.withOpacity(0.15) : Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: theme.brightness == Brightness.dark ? Colors.green.withOpacity(0.3) : Colors.green.shade200),
                                ),
                                child: Text(offer.id, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 13)),
                              ),
                              TextButton(
                                onPressed: isApplicable ? () => _finishApplication(offer.id) : null,
                                child: Text("APPLY", style: TextStyle(fontWeight: FontWeight.bold, color: isApplicable ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.3))),
                              ),
                            ],
                          ),
                          SizedBox(height: 12),
                          Text(offer.title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: theme.colorScheme.onSurface)),
                          SizedBox(height: 4),
                          Text(offer.description, style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5), fontSize: 12)),
                          
                          if (offer.paymentMethods.isNotEmpty || offer.promotionType.isNotEmpty) ...[
                            SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (offer.promotionType.isNotEmpty)
                                  _infoTag(offer.promotionType, theme.brightness == Brightness.dark ? Colors.blue.withOpacity(0.15) : Colors.blue.shade50, theme.brightness == Brightness.dark ? Colors.blueAccent : Colors.blue),
                                if (offer.paymentMethods.isNotEmpty)
                                  _infoTag("Pay via: ${offer.paymentMethods.join(', ')}", theme.brightness == Brightness.dark ? Colors.purple.withOpacity(0.15) : Colors.purple.shade50, theme.brightness == Brightness.dark ? Colors.purpleAccent : Colors.purple),
                                if (offer.endAt != null)
                                  _infoTag("Expires: ${offer.endAt!.day}/${offer.endAt!.month}", theme.brightness == Brightness.dark ? Colors.red.withOpacity(0.15) : Colors.red.shade50, theme.brightness == Brightness.dark ? Colors.redAccent : Colors.red),
                              ],
                            ),
                          ],
                          
                          if (!isApplicable)
                            Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: Text("Min. order amount ₹${offer.minOrderAmount} required", style: TextStyle(color: Colors.red, fontSize: 11)),
                            ),
                          if (offer.isBankOffer)
                            Container(
                              margin: EdgeInsets.only(top: 12),
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: theme.brightness == Brightness.dark ? Colors.orange.withOpacity(0.15) : Colors.orange.shade50, 
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.warning_amber_rounded, size: 14, color: Colors.orange),
                                  SizedBox(width: 8),
                                  Expanded(child: Text("Bank Offer: Card details required during application", style: TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.bold))),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTag(String text, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text, 
        style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.w600),
      ),
    );
  }
}
