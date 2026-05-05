import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/core/common%20repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common%20repo/cart/cart_notifier.dart';
import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/constants/razorpay_offer.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';
import 'package:sadhana_cart/features/payment/widget/available_offers_section.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/rating_tile_loader.dart';
import 'package:sadhana_cart/core/ui_template/clothing/widget/clothing%20details/edit_review.dart';
import 'package:sadhana_cart/core/ui_template/clothing/widget/clothing%20details/rating_tile.dart';
import 'package:sadhana_cart/core/ui_template/common%20widgets/product_price_rating.dart';
import 'package:sadhana_cart/core/ui_template/head%20phones/widgets/product_detail_row.dart';
import 'package:sadhana_cart/core/widgets/custom_carousel_slider.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_rating_widget.dart';
import 'package:sadhana_cart/core/widgets/custom_text_button.dart';
import 'package:sadhana_cart/core/widgets/custom_tile_dropdown.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/auth/view/sign%20up/view/sign_in_mobile.dart';
import 'package:sadhana_cart/features/payment/view/payment_main_page.dart';
import 'package:sadhana_cart/features/rating/model/rating_model.dart';
import 'package:sadhana_cart/features/rating/view%20model/rating_notifier.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/features/cart/view/cart_page_mobile.dart';

class AccessoriesScreen extends ConsumerStatefulWidget {
  final ProductModel product;
  const AccessoriesScreen({super.key, required this.product});

  @override
  ConsumerState<AccessoriesScreen> createState() => _AccessoriesScreenState();
}

class _AccessoriesScreenState extends ConsumerState<AccessoriesScreen> {
  @override
  void initState() {
    super.initState();
    // Record recently viewed product
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pid = widget.product.productid;
      if (pid != null && pid.isNotEmpty) {
        ref.read(userRecentlyViewedNotifierProvider.notifier).addProduct(pid);
      }
    });
  }

  void _checkStockAndProceed({
    required BuildContext context,
    required WidgetRef ref,
    required ProductModel product,
    required void Function(ProductModel, int, String) onStockAvailable,
  }) {
    final stock = product.stock ?? 0;
    if (stock <= 0) {
      showCustomSnackbar(context: context, message: "Stock not available", type: ToastType.error);
      return;
    }
    onStockAvailable(product, 0, "N/A");
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> productAdditionalData = widget.product.getDetailsByCategory();
    if (widget.product.category?.toLowerCase() == "accessories") {
      productAdditionalData.remove("gender");
    }

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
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
                  final bool isAlreadyInCart = cartItems.cart.any((c) => c.cart.productid == widget.product.productid);
                  final loader = ref.watch(cartLoadingProvider);
                  return AbsorbPointer(
                    absorbing: loader,
                    child: CustomElevatedButton(
                      child: loader ? const Loader() : Text(isAlreadyInCart ? AppLocalizations.of(context)!.goToCart : AppLocalizations.of(context)!.addToCart, style: customElevatedButtonTextStyle),
                      onPressed: () async {
                        if (!checkUser) { navigateTo(context: context, screen: const SignInMobile()); return; }
                        if (!isAlreadyInCart) {
                          await cartNotifier.addToCart(product: widget.product);
                          if (context.mounted) {
                            showCustomSnackbar(context: context, message: AppLocalizations.of(context)!.addedToCart, type: ToastType.success);
                            navigateTo(context: context, screen: const CartPageMobile());
                          }
                        } else {
                          navigateTo(context: context, screen: const CartPageMobile());
                        }
                      },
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
                  return CustomElevatedButton(
                    child: const Text("Buy now", style: customElevatedButtonTextStyle),
                    onPressed: () {
                      if (!checkUser) { navigateTo(context: context, screen: const SignInMobile()); return; }
                      _checkStockAndProceed(
                        context: context,
                        ref: ref,
                        product: widget.product,
                        onStockAvailable: (product, index, size) {
                          try {
                            if (DEFAULT_RAZORPAY_OFFER_ID != null && DEFAULT_RAZORPAY_OFFER_ID!.trim().isNotEmpty) {
                              final current = ref.read(razorpayOfferIdProvider);
                              if ((current == null || current.trim().isEmpty) && isValidRazorpayOfferId(DEFAULT_RAZORPAY_OFFER_ID)) {
                                ref.read(razorpayOfferIdProvider.notifier).state = DEFAULT_RAZORPAY_OFFER_ID!.trim();
                              }
                            }
                          } catch (_) {}
                          navigateTo(context: context, screen: PaymentMainPage(product: product, quantity: 1, selectedSize: size));
                        },
                      );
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
            AvailableOffersSection(
              productPrice: (widget.product.offerprice ?? widget.product.price ?? 0).toDouble(),
            ),
            CustomTileDropdown(title: "Description", value: Text(widget.product.description ?? "")),
            CustomTileDropdown(
              title: "Details",
              value: Column(
                children: productAdditionalData.entries.map((entry) => ProductDetailRow(title: entry.key.toString(), value: entry.value.toString())).toList(),
              ),
            ),
            Consumer(
              builder: (context, ref, child) {
                final String productId = widget.product.productid ?? '';
                final AsyncValue<List<RatingModel>> ratingAsync = productId.isNotEmpty ? ref.watch(specificProductrating(productId)) : const AsyncValue.data(<RatingModel>[]);
                return ratingAsync.when(
                  loading: () => const RatingTileLoader(),
                  error: (error, stack) => Center(child: Text("Error: ${error.toString()}")),
                  data: (ratingList) {
                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("${ratingList.length} Ratings", style: const TextStyle(color: AppColor.primaryColor, fontSize: 16, fontWeight: FontWeight.bold)),
                              CustomTextButton(
                                text: "Write a Review",
                                onPressed: () {
                                  if ((widget.product.productid ?? '').isEmpty) { showCustomSnackbar(context: context, message: "Product id missing", type: ToastType.error); return; }
                                  showRatingDialog(context: context, productId: widget.product.productid!, ref: ref);
                                },
                              ),
                            ],
                          ),
                        ),
                        ListView.builder(
                          itemCount: ratingList.length,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (context, index) {
                            final currentUser = FirebaseAuth.instance.currentUser?.uid;
                            final rating = ratingList[index];
                            return GestureDetector(
                              onTap: () {
                                if (rating.userId == currentUser) {
                                  showEditRatingDialog(context: context, ref: ref, productId: productId, ratingId: rating.ratingId, existingRating: rating.rating, existingReview: rating.comment, existingImages: rating.reviewImages);
                                } else {
                                  showCustomSnackbar(context: context, message: "You can't edit other user's review", type: ToastType.error);
                                }
                              },
                              child: RatingTile(
                                imageUrl: rating.image.isEmpty ? AppImages.noProfile : rating.image,
                                name: rating.userName,
                                rating: rating.rating,
                                review: rating.comment,
                                reviewImages: rating.reviewImages,
                              ),
                            );
                          },
                        ),
                      ],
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
