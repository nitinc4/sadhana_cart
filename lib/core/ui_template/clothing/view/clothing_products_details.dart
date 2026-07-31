import 'dart:developer';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common repo/cart/cart_notifier.dart';
import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/rating_tile_loader.dart';
import 'package:sadhana_cart/core/ui_template/clothing/widget/clothing details/edit_review.dart';
import 'package:sadhana_cart/core/ui_template/clothing/widget/clothing details/rating_tile.dart';
import 'package:sadhana_cart/core/ui_template/common widgets/product_price_rating.dart';
import 'package:sadhana_cart/core/ui_template/head phones/widgets/product_detail_row.dart';
import 'package:sadhana_cart/core/widgets/custom_carousel_slider.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_tile_dropdown.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/core/ui_template/common widgets/frequently_bought_together.dart';
import 'package:sadhana_cart/features/auth/view/sign up/view/sign_in_mobile.dart';
import 'package:sadhana_cart/features/payment/view/payment_main_page.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';
import 'package:sadhana_cart/features/payment/widget/available_offers_section.dart';
import 'package:sadhana_cart/features/rating/view model/rating_notifier.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

// cart screen
import 'package:sadhana_cart/features/cart/view/cart_page_mobile.dart';

import '../../../constants/razorpay_offer.dart';

class ClothingProductsDetails extends ConsumerStatefulWidget {
  final ProductModel product;

  const ClothingProductsDetails({super.key, required this.product});

  @override
  ConsumerState<ClothingProductsDetails> createState() =>
      _ClothingProductsDetailsState();
}

class _ClothingProductsDetailsState
    extends ConsumerState<ClothingProductsDetails> {
  @override
  void initState() {
    super.initState();
    log("ClothingProductsDetails Opened: ${widget.product.productid}");
    // Record recently viewed product
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pid = widget.product.productid;
      if (pid != null && pid.isNotEmpty) {
        ref.read(userRecentlyViewedNotifierProvider.notifier).addProduct(pid);
      }
    });
  }

  // -------- rating dialog --------
  void showRatingDialog({
    required BuildContext context,
    required String productId,
    required WidgetRef ref,
  }) {
    double selectedRating = 0.0;
    final commentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title:
              Text(AppLocalizations.of(context)!.writeAReviewDialogTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedRating = (index + 1).toDouble();
                          });
                          log("Rating selected: $selectedRating");
                        },
                        child: Icon(
                          index < selectedRating
                              ? Icons.star
                              : Icons.star_border,
                          color: Colors.amber,
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context)!
                          .writeYourReviewHere,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (selectedRating == 0) {
                      showCustomSnackbar(
                        context: context,
                        message: AppLocalizations.of(context)!
                            .pleaseSelectRating,
                        type: ToastType.error,
                      );
                      return;
                    }
                    if (commentController.text.isEmpty) {
                      showCustomSnackbar(
                        context: context,
                        message: AppLocalizations.of(context)!
                            .pleaseWriteReview,
                        type: ToastType.error,
                      );
                      return;
                    }

                    try {
                      final success =
                      await ref.read(ratingProvider.notifier).addrating(
                        productId: productId,
                        rating: selectedRating,
                        comment: commentController.text,
                      );

                      if (success && context.mounted) {
                        Navigator.pop(context);
                        showCustomSnackbar(
                          context: context,
                          message: AppLocalizations.of(context)!
                              .reviewSubmittedSuccessfully,
                          type: ToastType.success,
                        );
                        ref.invalidate(specificProductrating(productId));
                        ref
                            .read(ratingProvider.notifier)
                            .fetchProductRating(productId: productId);
                      } else if (context.mounted) {
                        showCustomSnackbar(
                          context: context,
                          message: AppLocalizations.of(context)!
                              .failedToSubmitReview,
                          type: ToastType.error,
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        showCustomSnackbar(
                          context: context,
                          message: 'Error: ${e.toString()}',
                          type: ToastType.error,
                        );
                      }
                    }
                  },
                  child: Text(AppLocalizations.of(context)!.save),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void checkStockAndProceed({
    required BuildContext context,
    required WidgetRef ref,
    required ProductModel product,
    required void Function(ProductModel, int, String) onStockAvailable,
  }) {
    final selectedSizeIndex = ref.read(clothingSizeProvider);
    final selectedSize = product.sizevariants!.isNotEmpty
        ? product.sizevariants![selectedSizeIndex].stock
        : widget.product.stock ?? 0;

    if (selectedSize <= 0) {
      showCustomSnackbar(
        context: context,
        message: AppLocalizations.of(context)!.stockNotAvailableForSize,
        type: ToastType.error,
      );
      return;
    }

    onStockAvailable(product, selectedSizeIndex, selectedSize.toString());
  }

  @override
  Widget build(BuildContext context) {
    final productData = widget.product.getDetailsByCategory();
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);

    final productId = widget.product.productid;
    if (productId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.orderDetailsTitle),
        ),
        body: Center(
          child: Text(
              AppLocalizations.of(context)!.productInfoIncomplete),
        ),
      );
    }

    final description =
        widget.product.description ?? "No description available";
    final sizeVariants = widget.product.sizevariants ?? [];

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,

      // -------- bottom bar --------
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Consumer(
                builder: (context, ref, child) {
                  final checkUser = ref.watch(authNotifierProvider);
                  final cartItems = ref.watch(cartProvider);
                  final cartNotifier = ref.read(cartProvider.notifier);
                  final bool isAlreadyInCart = cartItems.cart
                      .any((c) => c.cart.productid == productId);
                  final selectedSizeIndex = ref.watch(clothingSizeProvider);
                  final selected = sizeVariants.isNotEmpty &&
                      selectedSizeIndex < sizeVariants.length
                      ? sizeVariants[selectedSizeIndex].size
                      : "L";
                  final loader = ref.watch(cartLoadingProvider);

                  return AbsorbPointer(
                    absorbing: loader,
                    child: SizedBox(
                      height: 48,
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
                            final stock = sizeVariants.isNotEmpty &&
                                selectedSizeIndex < sizeVariants.length
                                ? sizeVariants[selectedSizeIndex].stock
                                : widget.product.stock ?? 0;

                            if (stock <= 0) {
                              showCustomSnackbar(
                                context: context,
                                message: AppLocalizations.of(context)!
                                    .stockNotAvailableForSize,
                                type: ToastType.error,
                              );
                              return;
                            }

                            await cartNotifier.addToCart(
                              product: widget.product,
                              size: selected,
                            );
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
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Consumer(
                builder: (context, ref, child) {
                  final checkUser = ref.watch(authNotifierProvider);
                  return SizedBox(
                    height: 48,
                    child: CustomElevatedButton(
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
                        checkStockAndProceed(
                          context: context,
                          ref: ref,
                          product: widget.product,
                          onStockAvailable: (
                              product,
                              index,
                              size,
                              ) {
                            navigateTo(
                              context: context,
                              screen: PaymentMainPage(
                                product: product,
                                quantity: 1,
                                selectedSize: size,
                              ),
                            );
                            // Set default Razorpay offer id before navigation
                            try {
                              if (DEFAULT_RAZORPAY_OFFER_ID != null && DEFAULT_RAZORPAY_OFFER_ID!.trim().isNotEmpty) {
                                final current = ref.read(razorpayOfferIdProvider);
                                if ((current == null || current.trim().isEmpty) && isValidRazorpayOfferId(DEFAULT_RAZORPAY_OFFER_ID)) {
                                  ref.read(razorpayOfferIdProvider.notifier).state = DEFAULT_RAZORPAY_OFFER_ID!.trim();
                                }
                              }
                            } catch (_) {}
                          },
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // -------- body --------
      body: SingleChildScrollView(
        child: Column(
          children: [
            CustomCarouselSlider(product: widget.product),
            SizedBox(
              width: size.width,
              child: Column(
                children: [
                  ProductPriceRating(product: widget.product),

                  // ✅ Available Offers Section (Coupons)
                  AvailableOffersSection(
                    productPrice: (widget.product.offerprice ?? widget.product.price ?? 0).toDouble(),
                  ),

                  // ✅ Delivery info green banner under price
                  const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: _DeliveryInfoBanner(
                      text: "Delivery in 5–7 business days",
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // -------- Size card --------
            if (sizeVariants.isNotEmpty)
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
                    padding: const EdgeInsets.all(12),
                    child: Consumer(
                      builder: (context, ref, child) {
                        final selectedSizeIndex =
                        ref.watch(clothingSizeProvider);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.size,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: List.generate(
                                  sizeVariants.length,
                                      (index) {
                                    final sizeItem = sizeVariants[index];
                                    if (sizeItem.size.toLowerCase() ==
                                        'nan' ||
                                        sizeItem.size.trim().isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    final isSelected =
                                        index == selectedSizeIndex;

                                    return GestureDetector(
                                      onTap: () {
                                        ref
                                            .read(
                                          clothingSizeProvider.notifier,
                                        )
                                            .state = index;
                                      },
                                      child: Container(
                                        height: 40,
                                        width: 60,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? theme.colorScheme.primary
                                              : theme.colorScheme.surface,
                                          borderRadius:
                                          BorderRadius.circular(6),
                                          border: Border.all(
                                            color: isSelected
                                                ? theme
                                                .colorScheme.primary
                                                : theme.dividerColor,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: theme.shadowColor
                                                  .withOpacity(0.06),
                                              blurRadius: 4,
                                              offset:
                                              const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          sizeItem.size,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: isSelected
                                                ? theme.colorScheme
                                                .onPrimary
                                                : theme.colorScheme
                                                .onSurface,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),

            // -------- Description card --------
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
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
                      description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // -------- Details card --------
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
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
                    value: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: productData.entries
                          .map(
                            (entry) => ProductDetailRow(
                          title: entry.key.toString(),
                          value: entry.value.toString(),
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

            const SizedBox(height: 12),

            // -------- Ratings summary + histogram + list --------
            Consumer(
              builder: (context, ref, child) {
                final ratingAsync =
                ref.watch(specificProductrating(productId));

                return ratingAsync.when(
                  loading: () => const RatingTileLoader(),
                  error: (error, stack) => Center(
                    child: Text(
                      AppLocalizations.of(context)!.errorLoadingReviews(
                        error.toString(),
                      ),
                    ),
                  ),
                  data: (ratings) {
                    final total = ratings.length;
                    final avg = total == 0
                        ? 0.0
                        : ratings
                        .map((e) => e.rating)
                        .reduce((a, b) => a + b) /
                        total;

                    const int maxToShow = 5;
                    final int showCount =
                    total > maxToShow ? maxToShow : total;

                    final Map<int, int> count = {
                      5: 0,
                      4: 0,
                      3: 0,
                      2: 0,
                      1: 0,
                    };
                    for (var r in ratings) {
                      final star = (r.rating).round();
                      if (count.containsKey(star)) {
                        count[star] = count[star]! + 1;
                      }
                    }

                    return Padding(
                      padding:
                      const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // SUMMARY + HISTOGRAM
                          Row(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    avg.toStringAsFixed(1),
                                    style: theme
                                        .textTheme.headlineLarge
                                        ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Row(
                                    children: List.generate(
                                      5,
                                          (_) => Icon(
                                        Icons.star,
                                        size: 16,
                                        color: theme
                                            .colorScheme.secondary,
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
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  children: [5, 4, 3, 2, 1].map((star) {
                                    final percent = total == 0
                                        ? 0.0
                                        : count[star]! / total;
                                    return Padding(
                                      padding:
                                      const EdgeInsets.symmetric(
                                        vertical: 3,
                                      ),
                                      child: Row(
                                        children: [
                                          Text(
                                            "$star",
                                            style: theme
                                                .textTheme.bodySmall
                                                ?.copyWith(
                                              fontSize: 12,
                                              fontWeight:
                                              FontWeight.w500,
                                            ),
                                          ),
                                          Icon(
                                            Icons.star,
                                            size: 12,
                                            color: theme.colorScheme
                                                .secondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius:
                                              BorderRadius.circular(
                                                6,
                                              ),
                                              child:
                                              LinearProgressIndicator(
                                                minHeight: 6,
                                                value: percent,
                                                backgroundColor: theme
                                                    .dividerColor,
                                                valueColor:
                                                AlwaysStoppedAnimation(
                                                  theme.colorScheme
                                                      .primary,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            "${(percent * 100).round()}%",
                                            style: theme
                                                .textTheme.bodySmall
                                                ?.copyWith(
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          // WRITE A REVIEW BUTTON
                          Align(
                            alignment: Alignment.centerRight,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius:
                                BorderRadius.circular(999),
                                gradient: LinearGradient(
                                  colors: [
                                    theme.colorScheme.primary,
                                    theme.colorScheme.primary
                                        .withOpacity(0.85),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.shadowColor
                                        .withOpacity(0.15),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  elevation: 0,
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  padding:
                                  const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(999),
                                  ),
                                ),
                                onPressed: () {
                                  final currentUser =
                                      FirebaseAuth.instance.currentUser;

                                  if (currentUser == null) {
                                    navigateTo(
                                      context: context,
                                      screen: const SignInMobile(),
                                    );
                                    return;
                                  }

                                  showRatingDialog(
                                    context: context,
                                    productId: productId,
                                    ref: ref,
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
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 8),

                          // LIST OF REVIEWS (first 5)
                          if (ratings.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius:
                                BorderRadius.circular(12),
                              ),
                              child: Text(
                                AppLocalizations.of(context)!
                                    .noReviewsYet,
                                style: theme.textTheme.bodyMedium,
                              ),
                            )
                          else ...[
                            ListView.builder(
                              shrinkWrap: true,
                              physics:
                              const NeverScrollableScrollPhysics(),
                              itemCount: showCount,
                              itemBuilder: (context, index) {
                                final rating = ratings[index];
                                final currentUser =
                                    FirebaseAuth.instance
                                        .currentUser?.uid;

                                return RatingTile(
                                  imageUrl: rating.image.isEmpty
                                      ? AppImages.noProfile
                                      : rating.image,
                                  name: rating.userName,
                                  rating: rating.rating,
                                  review: rating.comment,
                                  reviewImages: rating.reviewImages,
                                  showEdit:
                                  rating.userId == currentUser,
                                  onEdit: () {
                                    showEditRatingDialog(
                                      context: context,
                                      ref: ref,
                                      productId: productId,
                                      ratingId: rating.ratingId,
                                      existingRating:
                                      rating.rating,
                                      existingReview:
                                      rating.comment,
                                      existingImages:
                                      rating.reviewImages,
                                    );
                                  },
                                );
                              },
                            ),

                            if (total > maxToShow)
                              Align(
                                alignment: Alignment.center,
                                child: TextButton(
                                  onPressed: () {
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      builder: (ctx) {
                                        return DraggableScrollableSheet(
                                          expand: false,
                                          builder:
                                              (ctx, controller) {
                                            return Container(
                                              padding:
                                              const EdgeInsets.all(
                                                12,
                                              ),
                                              child: ListView.builder(
                                                controller:
                                                controller,
                                                itemCount:
                                                ratings.length,
                                                itemBuilder:
                                                    (context, index) {
                                                  final rating =
                                                  ratings[index];
                                                  final currentUser =
                                                      FirebaseAuth
                                                          .instance
                                                          .currentUser
                                                          ?.uid;

                                                  return RatingTile(
                                                    imageUrl: rating
                                                        .image
                                                        .isEmpty
                                                        ? AppImages
                                                        .noProfile
                                                        : rating.image,
                                                    name: rating
                                                        .userName,
                                                    rating:
                                                    rating.rating,
                                                    review:
                                                    rating.comment,
                                                    reviewImages:
                                                    rating.reviewImages,
                                                    showEdit: rating
                                                        .userId ==
                                                        currentUser,
                                                    onEdit: () {
                                                      Navigator.pop(
                                                          ctx);
                                                      showEditRatingDialog(
                                                        context:
                                                        context,
                                                        ref: ref,
                                                        productId:
                                                        productId,
                                                        ratingId: rating
                                                            .ratingId,
                                                        existingRating:
                                                        rating
                                                            .rating,
                                                        existingReview:
                                                        rating
                                                            .comment,
                                                        existingImages:
                                                        rating
                                                            .reviewImages,
                                                      );
                                                    },
                                                  );
                                                },
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    );
                                  },
                                  child: Text(
                                    AppLocalizations.of(context)!
                                        .showMoreReviews,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                          ],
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

/// Green delivery info banner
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
