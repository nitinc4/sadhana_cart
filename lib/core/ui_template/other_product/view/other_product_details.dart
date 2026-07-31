import 'dart:developer' show log;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common repo/cart/cart_notifier.dart';
import 'package:sadhana_cart/core/constants/razorpay_offer.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/rating_tile_loader.dart';
import 'package:sadhana_cart/core/ui_template/clothing/widget/clothing details/edit_review.dart';
import 'package:sadhana_cart/core/ui_template/clothing/widget/clothing details/rating_tile.dart';
import 'package:sadhana_cart/core/ui_template/common widgets/product_price_rating.dart';
import 'package:sadhana_cart/core/ui_template/head phones/widgets/product_detail_row.dart';
import 'package:sadhana_cart/core/widgets/custom_carousel_slider.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_rating_widget.dart'; // showRatingDialog
import 'package:sadhana_cart/core/ui_template/common widgets/frequently_bought_together.dart';
import 'package:sadhana_cart/core/widgets/custom_tile_dropdown.dart'
    show CustomTileDropdown;
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/auth/view/sign up/view/sign_in_mobile.dart';
import 'package:sadhana_cart/features/payment/view/payment_main_page.dart';
import 'package:sadhana_cart/features/rating/view model/rating_notifier.dart';
import 'package:sadhana_cart/features/cart/view/cart_page_mobile.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';
import 'package:sadhana_cart/features/payment/widget/available_offers_section.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

import '../../../disposable/disposable.dart';

class OtherProductDetails extends ConsumerStatefulWidget {
  final ProductModel product;
  const OtherProductDetails({super.key, required this.product});

  @override
  ConsumerState<OtherProductDetails> createState() =>
      _OtherProductDetailsState();
}

class _OtherProductDetailsState extends ConsumerState<OtherProductDetails> {
  @override
  void initState() {
    super.initState();
    log("OtherProductDetails Opened: ${widget.product.productid}");
    // record recently viewed product for recommendations
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pid = widget.product.productid;
      if (pid != null && pid.isNotEmpty) {
        ref.read(userRecentlyViewedNotifierProvider.notifier).addProduct(pid);
      }
    });
  }

  void _checkStockAndBuyNow(BuildContext context) {
    final stock = widget.product.stock ?? 0;
    if (stock <= 0) {
      showCustomSnackbar(
        context: context,
        message: AppLocalizations.of(context)!.stockNotAvailable,
        type: ToastType.error,
      );
      return;
    }

    // If a default Razorpay offer id is configured, set it in provider so it shows up in checkout
    try {
      if (DEFAULT_RAZORPAY_OFFER_ID != null && DEFAULT_RAZORPAY_OFFER_ID!.trim().isNotEmpty) {
        final current = ref.read(razorpayOfferIdProvider);
        if ((current == null || current.trim().isEmpty) && isValidRazorpayOfferId(DEFAULT_RAZORPAY_OFFER_ID)) {
          ref.read(razorpayOfferIdProvider.notifier).state = DEFAULT_RAZORPAY_OFFER_ID!.trim();
          log('Set default Razorpay offer id before navigation');
        }
      }
    } catch (e) {
      log('Failed to set default offer id: $e');
    }

    navigateTo(
      context: context,
      screen: PaymentMainPage(product: widget.product, quantity: 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productId = widget.product.productid;
    final productData = widget.product.getDetailsByCategory();

    if (productId == null) {
      return Scaffold(
        body: Center(
          child: Text(AppLocalizations.of(context)!.invalidProduct),
        ),
      );
    }

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Add to cart / Go to cart
            Expanded(
              child: Consumer(
                builder: (context, ref, child) {
                  final checkUser = ref.watch(authNotifierProvider);
                  final cartItems = ref.watch(cartProvider);
                  final cartNotifier = ref.read(cartProvider.notifier);
                  final loader = ref.watch(cartLoadingProvider);

                  final isAlreadyInCart = cartItems.cart
                      .any((c) => c.cart.productid == productId);

                  return AbsorbPointer(
                    absorbing: loader,
                    child: CustomElevatedButton(
                      child: loader
                          ? const Loader()
                          : Text(
                        isAlreadyInCart
                            ? AppLocalizations.of(context)!.goToCart
                            : AppLocalizations.of(context)!.addToCart,
                        style: customElevatedButtonTextStyle,
                      ),
                      onPressed: () async {
                        if (!checkUser) {
                          navigateTo(
                            context: context,
                            screen: const SignInMobile(),
                          );
                          return;
                        }

                        if (!isAlreadyInCart) {
                          final stock = widget.product.stock ?? 0;
                          if (stock <= 0) {
                            if (context.mounted) {
                              showCustomSnackbar(
                                context: context,
                                message: AppLocalizations.of(context)!
                                    .stockNotAvailable,
                                type: ToastType.error,
                              );
                            }
                            return;
                          }

                          await cartNotifier.addToCart(
                              product: widget.product);
                          if (context.mounted) {
                            showCustomSnackbar(
                              context: context,
                              message: AppLocalizations.of(context)!
                                  .addedToCart,
                              type: ToastType.success,
                            );
                            navigateTo(
                              context: context,
                              screen: const CartPageMobile(),
                            );
                          }
                        } else {
                          navigateTo(
                            context: context,
                            screen: const CartPageMobile(),
                          );
                        }
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            // Buy now
            Expanded(
              child: Consumer(
                builder: (context, ref, child) {
                  final checkUser = ref.read(authNotifierProvider);
                  return CustomElevatedButton(
                    child: Text(
                      AppLocalizations.of(context)!.buyNow,
                      style: customElevatedButtonTextStyle,
                    ),
                    onPressed: () {
                      if (!checkUser) {
                        navigateTo(
                          context: context,
                          screen: const SignInMobile(),
                        );
                        return;
                      }
                      _checkStockAndBuyNow(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            CustomCarouselSlider(product: widget.product),
            ProductPriceRating(product: widget.product),

            // ✅ Available Offers Section (Coupons)
            AvailableOffersSection(
              productPrice: (widget.product.offerprice ?? widget.product.price ?? 0).toDouble(),
            ),

            // ✅ Delivery info green banner
            const Padding(
              padding:
              EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: _DeliveryInfoBanner(
                text: "Delivery in 5–7 business days",
              ),
            ),

            // Description – Card
            Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Card(
                elevation: 2,
                color: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: CustomTileDropdown(
                    title: AppLocalizations.of(context)!.description,
                    initiallyExpanded: true,
                    value: Text(
                      widget.product.description ??
                          AppLocalizations.of(context)!.noDescription,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Details – Card
            Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Card(
                elevation: 2,
                color: theme.colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: CustomTileDropdown(
                    title: AppLocalizations.of(context)!.details,
                    initiallyExpanded: false,
                    value: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: productData.entries
                          .map(
                            (e) => Padding(
                          padding:
                          const EdgeInsets.symmetric(vertical: 4),
                          child: ProductDetailRow(
                            title: e.key.toString(),
                            value: e.value.toString(),
                          ),
                        ),
                      )
                          .toList(),
                    ),
                  ),
                ),
              ),
            ),

            // Frequently Bought Together Section
            FrequentlyBoughtTogether(product: widget.product),

            /// ================= RATINGS SUMMARY + HISTOGRAM + LIST =================
            Consumer(
              builder: (context, ref, child) {
                final ratingAsync =
                ref.watch(specificProductrating(productId));

                return ratingAsync.when(
                  loading: () => const RatingTileLoader(),
                  error: (e, _) => Center(child: Text(e.toString())),
                  data: (ratings) {
                    final total = ratings.length;

                    final avg = total == 0
                        ? 0.0
                        : ratings
                        .map((e) => e.rating)
                        .reduce((a, b) => a + b) /
                        total;

                    final Map<int, int> count = {
                      5: 0,
                      4: 0,
                      3: 0,
                      2: 0,
                      1: 0
                    };

                    for (var r in ratings) {
                      final star = (r.rating).round();
                      if (count.containsKey(star)) {
                        count[star] = count[star]! + 1;
                      }
                    }

                    final bg = theme.colorScheme.background;
                    final surface = theme.colorScheme.surface;
                    final onSurface = theme.colorScheme.onSurface;
                    final primary = theme.colorScheme.primary;
                    final secondary = theme.colorScheme.secondary;

                    return Container(
                      width: double.infinity,
                      color: bg,
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 16),

                          // SUMMARY + HISTOGRAM
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // LEFT: average + stars + total
                                Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      avg.toStringAsFixed(1),
                                      style: theme
                                          .textTheme.headlineLarge
                                          ?.copyWith(
                                          fontWeight:
                                          FontWeight.bold),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: List.generate(
                                        5,
                                            (_) => Icon(
                                          Icons.star,
                                          size: 16,
                                          color: secondary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      AppLocalizations.of(context)!
                                          .totalRatings(total),
                                      style: theme
                                          .textTheme.bodySmall
                                          ?.copyWith(
                                        color: onSurface
                                            .withOpacity(0.7),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(width: 16),

                                // RIGHT: bars
                                Expanded(
                                  child: Column(
                                    children: List<Widget>.generate(
                                        5, (i) {
                                      final star = 5 - i;
                                      final percent = total == 0
                                          ? 0.0
                                          : count[star]! / total;

                                      return Padding(
                                        padding:
                                        const EdgeInsets.symmetric(
                                            vertical: 3),
                                        child: Row(
                                          children: [
                                            Text(
                                              "$star",
                                              style: theme.textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                  fontSize: 12,
                                                  fontWeight:
                                                  FontWeight
                                                      .w500),
                                            ),
                                            const SizedBox(width: 6),
                                            Icon(
                                              Icons.star,
                                              size: 12,
                                              color: secondary,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: ClipRRect(
                                                borderRadius:
                                                BorderRadius
                                                    .circular(6),
                                                child:
                                                LinearProgressIndicator(
                                                  minHeight: 6,
                                                  value: percent,
                                                  backgroundColor:
                                                  theme.dividerColor,
                                                  valueColor:
                                                  AlwaysStoppedAnimation(
                                                      primary),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              "${(percent * 100).round()}%",
                                              style: theme.textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                  fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // WRITE A REVIEW
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius:
                                  BorderRadius.circular(999),
                                  gradient: LinearGradient(
                                    colors: [
                                      primary,
                                      primary.withOpacity(0.85),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: onSurface
                                          .withOpacity(0.12),
                                      blurRadius: 6,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    elevation: 0,
                                    backgroundColor:
                                    Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 10,
                                    ),
                                    shape:
                                    RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(999),
                                    ),
                                  ),
                                  onPressed: () {
                                    final currentUser =
                                        FirebaseAuth.instance
                                            .currentUser;

                                    if (currentUser == null) {
                                      showCustomSnackbar(
                                        context: context,
                                        message:
                                        "Please login to write a review",
                                        type: ToastType.error,
                                      );

                                      Future.delayed(
                                        const Duration(
                                            milliseconds: 400),
                                            () {
                                          navigateTo(
                                            context: context,
                                            screen:
                                            const SignInMobile(),
                                          );
                                        },
                                      );

                                      return;
                                    }

                                    showRatingDialog(
                                      context: context,
                                      ref: ref,
                                      productId: productId,
                                    );
                                  },
                                  icon: Icon(
                                    Icons.edit_note_rounded,
                                    size: 20,
                                    color:
                                    theme.colorScheme.onPrimary,
                                  ),
                                  label: Text(
                                    AppLocalizations.of(context)!
                                        .writeAReview,
                                    style: theme
                                        .textTheme.bodyMedium
                                        ?.copyWith(
                                      color: theme
                                          .colorScheme.onPrimary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // LIST OF REVIEWS
                          if (ratings.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: surface,
                                  borderRadius:
                                  BorderRadius.circular(12),
                                ),
                                child: Text(
                                  AppLocalizations.of(context)!
                                      .noReviewsYet,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                            )
                          else
                            ListView.builder(
                              shrinkWrap: true,
                              physics:
                              const NeverScrollableScrollPhysics(),
                              itemCount: ratings.length,
                              itemBuilder: (context, index) {
                                final rating = ratings[index];
                                final currentUser = FirebaseAuth
                                    .instance.currentUser?.uid;

                                return RatingTile(
                                  imageUrl: rating.image,
                                  name: rating.userName,
                                  rating: rating.rating,
                                  review: rating.comment,
                                  reviewImages: rating.reviewImages,
                                  showEdit:
                                  rating.userId == currentUser,
                                  onEdit: () => showEditRatingDialog(
                                    context: context,
                                    ref: ref,
                                    productId: productId,
                                    ratingId: rating.ratingId,
                                    existingRating: rating.rating,
                                    existingReview: rating.comment,
                                    existingImages:
                                    rating.reviewImages,
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Green delivery info banner used under price section
class _DeliveryInfoBanner extends StatelessWidget {
  final String text;
  const _DeliveryInfoBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final green = Colors.green;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: green.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: green.withOpacity(0.5),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: green.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.local_shipping_rounded,
              size: 18,
              color: theme.brightness == Brightness.dark ? Colors.greenAccent : Colors.green.shade700,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.brightness == Brightness.dark ? Colors.greenAccent : Colors.green.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
