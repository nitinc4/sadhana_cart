import 'dart:async';
import 'dart:developer';
import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';
import 'package:sadhana_cart/features/payment/controller/payment_controller.dart';
import 'package:sadhana_cart/features/payment/view/coupon_page.dart';
import 'package:sadhana_cart/features/payment/view/order_address.dart';
import 'package:sadhana_cart/features/payment/view/saved_address_page.dart';
import 'package:sadhana_cart/features/profile/widget/address/view model/address_notifier.dart';
import 'package:sadhana_cart/features/payment/widget/custom_check_box.dart';
import 'package:sadhana_cart/features/payment/widget/payment_option_tile.dart';
import 'package:sadhana_cart/features/wallet/provider/wallet_provider.dart';

class PaymentMainPage extends ConsumerStatefulWidget {
  final ProductModel product;
  final int quantity;
  final String? selectedSize;
  final double? shippingCharges;

  const PaymentMainPage({
    super.key,
    required this.product,
    required this.quantity,
    this.selectedSize,
    this.shippingCharges,
  });

  @override
  ConsumerState<PaymentMainPage> createState() => _PaymentMainPageState();
}

class _PaymentMainPageState extends ConsumerState<PaymentMainPage> {
  String? _selectedMethod;
  bool _isLoading = false;
  bool _useWalletCoins = false;
  int _processingStep = 0;
  final List<String> _steps = [
    "Confirming items...",
    "Securing payment...",
    "Finalizing order...",
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(addressprovider.notifier).updateAddress();
      ref.read(razorpayOfferIdProvider.notifier).state = null;
    });
  }

  double _calculateBaseTotal() {
    final price = widget.product.offerprice ?? widget.product.price ?? 0;
    return (price * widget.quantity).toDouble();
  }

  double _calculateTotal({bool forGateway = false}) {
    double base = _calculateBaseTotal();
    final appliedOfferId = ref.read(razorpayOfferIdProvider);
    if (appliedOfferId != null) {
      final offers = ref.read(allAvailableOffersProvider).valueOrNull ?? [];
      final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedOfferId, orElse: () => null);
      
      if (offer != null) {
        final discount = offer.calculateDiscount(base);
        if ((!offer.isRazorpay || !forGateway) && discount > 0) {
          base -= discount;
        }
      }
    }
    if (_useWalletCoins) {
      base -= (ref.read(usedCoinsProvider));
    }
    return base + (widget.shippingCharges ?? 0);
  }

  Future<void> _placeOrder() async {
    final addressState = ref.read(addressprovider);
    final selectedIndex = ref.read(addressRadioButtonProvider);
    final acceptedTerms = ref.read(orderAcceptTerms);

    if (addressState.addresses.isEmpty) {
       showCustomSnackbar(context: context, message: "Please add an address", type: ToastType.error);
       return;
    }
    if (_selectedMethod == null) {
      showCustomSnackbar(context: context, message: "Please select payment method", type: ToastType.info);
      return;
    }
    if (!acceptedTerms) {
      showCustomSnackbar(context: context, message: "Please accept Terms & Conditions", type: ToastType.info);
      return;
    }

    if (_isLoading) return;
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
      final selectedAddress = (selectedIndex < addressState.addresses.length) 
          ? addressState.addresses[selectedIndex] 
          : addressState.addresses.first;

      await ref.read(paymentControllerProvider).processPayment(
        context: context,
        amount: _calculateTotal(forGateway: true), // Pass full amount for Razorpay to handle discount
        method: _selectedMethod!,
        address: selectedAddress,
        product: widget.product,
        quantity: widget.quantity,
        size: widget.selectedSize,
        ref: ref,
      );
    } catch (e) {
      log("Order Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final acceptedTerms = ref.watch(orderAcceptTerms);
    final baseTotal = _calculateBaseTotal();
    final payableTotal = _calculateTotal();

    return Scaffold(
      backgroundColor: theme.brightness == Brightness.dark 
          ? theme.scaffoldBackgroundColor 
          : Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Review Order", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        elevation: 0,
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface, 
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.dark 
                  ? Colors.black26 
                  : Colors.black.withOpacity(0.05), 
              blurRadius: 10, 
              offset: const Offset(0, -5)
            )
          ]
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
                            height: 20, width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FadeInUp(
                              key: ValueKey(_processingStep),
                              child: Text(
                                _steps[_processingStep],
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : CustomElevatedButton(
                      onPressed: _placeOrder,
                      child: Text("Place Order", style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.onPrimary, fontSize: 16)),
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
                  border: Border.all(color: theme.dividerColor)
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Deliver to:", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface.withOpacity(0.6))),
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SavedAddressPage())),
                          style: TextButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary.withOpacity(0.1), 
                            minimumSize: Size.zero, 
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4)
                          ),
                          child: Text("CHANGE", style: TextStyle(color: AppColor.primaryColor, fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const OrderAddress(),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(child: _buildSectionHeader("Item Review", Icons.shopping_bag_outlined)),
            SliverToBoxAdapter(child: _buildProductTile(theme)),
            SliverToBoxAdapter(child: _buildOffersSection(theme, baseTotal)),
            SliverToBoxAdapter(child: _buildSectionHeader("Payment Method", Icons.payment_outlined)),
            SliverToBoxAdapter(child: _buildPaymentOptions(theme, payableTotal)),
            SliverToBoxAdapter(child: _buildSectionHeader("Price Details", Icons.description_outlined)),
            SliverToBoxAdapter(child: _buildPriceBreakup(theme, baseTotal, payableTotal)),
            SliverToBoxAdapter(child: _buildTerms(acceptedTerms)),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
          const SizedBox(width: 8),
          Text(title.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.1, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6))),
        ],
      ),
    );
  }

  Widget _buildProductTile(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface, 
        borderRadius: BorderRadius.circular(12), 
        border: Border.all(color: theme.dividerColor)
      ),
      child: Row(
        children: [
          Container(
            height: 90, width: 70,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8), 
              color: theme.brightness == Brightness.dark 
                  ? Colors.white10 
                  : Colors.grey.shade50
            ),
            child: widget.product.images?.isNotEmpty == true
                ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(widget.product.images![0], fit: BoxFit.cover))
                : const Icon(Icons.image_not_supported),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.product.name ?? "Product", maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                if (widget.selectedSize != null) Text("Size: ${widget.selectedSize}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                Text("Qty: ${widget.quantity}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 8),
                Text("₹ ${(widget.product.offerprice ?? widget.product.price ?? 0).toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColor.primaryColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOffersSection(ThemeData theme, double baseTotal) {
    final appliedId = ref.watch(razorpayOfferIdProvider);
    return Column(
      children: [
        _buildSectionHeader("Offers & Benefits", Icons.redeem),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface, 
            borderRadius: BorderRadius.circular(12), 
            border: Border.all(color: theme.dividerColor)
          ),
          child: Column(
            children: [
              _buildWalletToggle(theme),
              const Divider(height: 1),
              appliedId == null
                  ? ListTile(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CouponPage(orderAmount: baseTotal))),
                      leading: const Icon(Icons.confirmation_num_outlined, color: Colors.orange),
                      title: const Text("Apply Coupon", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: const Text("Check available offers", style: TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.chevron_right),
                    )
                  : ListTile(
                      leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.check, color: Colors.white, size: 16)),
                      title: Text(appliedId, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 14)),
                      subtitle: const Text("Coupon applied successfully", style: TextStyle(fontSize: 11)),
                      trailing: TextButton(onPressed: () => ref.read(razorpayOfferIdProvider.notifier).state = null, child: const Text("REMOVE", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 12))),
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWalletToggle(ThemeData theme) {
    return Consumer(builder: (context, ref, child) {
      final coins = ref.watch(walletProvider).valueOrNull ?? 0;
      
      final base = _calculateBaseTotal();
      final appliedOfferId = ref.watch(razorpayOfferIdProvider);
      double discount = 0;
      if (appliedOfferId != null) {
        final offers = ref.read(allAvailableOffersProvider).valueOrNull ?? [];
        final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedOfferId, orElse: () => null);
        if (offer != null) discount = offer.calculateDiscount(base);
      }
      
      final currentSubtotal = base - discount;
      final maxWalletUsage = (currentSubtotal * 0.10).floor();
      final usableCoins = [coins, currentSubtotal.toInt(), maxWalletUsage].reduce((a, b) => a < b ? a : b);
      

      return SwitchListTile(
        value: _useWalletCoins,
        onChanged: coins > 0 ? (v) {
          setState(() => _useWalletCoins = v);
          ref.read(usedCoinsProvider.notifier).state = v ? usableCoins : 0;
        } : null,
        title: const Text("Use Wallet Coins", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text("Use up to $usableCoins coins (Available: $coins)", style: const TextStyle(fontSize: 12)),
        secondary: const Icon(Icons.account_balance_wallet_outlined, color: Colors.blue),
      );
    });
  }

  Widget _buildPaymentOptions(ThemeData theme, double currentTotal) {
    final appliedId = ref.watch(razorpayOfferIdProvider);
    final offers = ref.watch(allAvailableOffersProvider).valueOrNull ?? [];
    final offer = offers.cast<Offer?>().firstWhere((o) => o?.id == appliedId, orElse: () => null);
    final isRazorpayOffer = offer?.isRazorpay ?? false;
    // If a razorpay offer is applied, we must use ONLINE payment.
    if (isRazorpayOffer && _selectedMethod == "COD") {
       Future.microtask(() => setState(() => _selectedMethod = "ONLINE"));
    }

    return Column(
      children: [
        if (!isRazorpayOffer) ...[
          PaymentOptionTile(
            title: "Cash On Delivery", description: "Pay at delivery", price: "₹${currentTotal.toStringAsFixed(2)}",
            selected: _selectedMethod == "COD",
            onTap: () => setState(() => _selectedMethod = "COD"),
          ),
          const SizedBox(height: 12),
        ],
        PaymentOptionTile(
          title: "Online Payment", description: "UPI, Cards, etc.", price: "₹${currentTotal.toStringAsFixed(2)}",
          selected: _selectedMethod == "ONLINE",
          onTap: () => setState(() => _selectedMethod = "ONLINE"),
        ),
      ],
    );
  }

  Widget _buildPriceBreakup(ThemeData theme, double base, double payable) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface, 
        borderRadius: BorderRadius.circular(12), 
        border: Border.all(color: theme.dividerColor)
      ),
      child: Column(
        children: [
          _row("Items Total", "₹ ${base.toStringAsFixed(2)}"),
          if (base > (payable - (widget.shippingCharges ?? 0))) 
            _row("Offers Discount", "- ₹ ${(base - (payable - (widget.shippingCharges ?? 0))).toStringAsFixed(2)}", isDiscount: true),
          _row("Delivery Fee", (widget.shippingCharges ?? 0) == 0 ? "FREE" : "₹ ${widget.shippingCharges?.toStringAsFixed(2)}", isGreen: (widget.shippingCharges ?? 0) == 0),
          const Divider(height: 24),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text("Order Total", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
            Text("₹ ${payable.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: AppColor.primaryColor)),
          ]),
        ],
      ),
    );
  }

  Widget _row(String l, String v, {bool isDiscount = false, bool isGreen = false}) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(l, style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), fontSize: 14)),
      Text(v, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDiscount || isGreen ? Colors.green : Theme.of(context).colorScheme.onSurface)),
    ]));
  }

  Widget _buildTerms(bool accepted) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(children: [
        CustomCheckBox(value: accepted, onChanged: (v) => ref.read(orderAcceptTerms.notifier).state = v!),
        const SizedBox(width: 12),
        const Text("I agree to the Terms and Conditions", style: TextStyle(fontSize: 12, color: Colors.blueGrey)),
      ]),
    );
  }
}
