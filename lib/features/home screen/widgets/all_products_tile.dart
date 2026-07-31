import 'dart:developer';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/core/constants/constants.dart';
import 'package:sadhana_cart/core/helper/cache_manager_helper.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/image_loader.dart';
import 'package:sadhana_cart/core/common repo/favorite/fav_model_notifier.dart';
import 'package:sadhana_cart/core/common services/favorite/favorite_service.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/features/rating/view model/rating_notifier.dart';
import 'package:collection/collection.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';

class AllProductsTile extends ConsumerWidget {
  final ProductModel product;

  const AllProductsTile({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // compute discount percent if available
    final double orig = (product.price ?? 0).toDouble();
    final double offer = (product.offerprice ?? product.price ?? 0).toDouble();
    final int discountPercent = (orig > 0 && orig > offer)
        ? ((orig - offer) / orig * 100).round()
        : 0;

    return GestureDetector(
      onTap: () {
        log(product.category ?? "No Category");
        if ((product.productid ?? '').isEmpty) {
          log('Product missing productid, skipping navigation');
          return;
        }
        log(product.productid!);
        navigateToProductDesignBasedOnCategory(
          context: context,
          categoryName: product.category?.toLowerCase() ?? "",
          product: product,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface, // adaptive
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.onSurface.withOpacity(isDark ? 0.06 : 0.04)),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(isDark ? 0.45 : 0.18),
              blurRadius: 12,
              spreadRadius: 0.5,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image section expanded to fill available vertical space
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: product.images?.isNotEmpty == true
                          ? product.images![0]
                          : "",
                      errorWidget: (context, _, _) => const ImageLoader(),
                      placeholder: (context, _) => const ImageLoader(),
                      fit: BoxFit.cover,
                      cacheManager: CustomCacheManager.cacheManager,
                    ),
                    // bottom gradient to improve overlay readability
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              (isDark ? Colors.black54 : Colors.black26),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // discount badge (top-left)
                    if (discountPercent > 0)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 6),
                            ],
                          ),
                          child: Text(
                            "$discountPercent% OFF",
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    // Heart icon (top-right)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Consumer(
                        builder: (context, ref, child) {
                          final favSet = ref.watch(favoriteModelProvider);
                          final isLoggedIn = ref.watch(authNotifierProvider);
                          
                          final model = favSet.firstWhereOrNull(
                            (e) => e.productid == product.productid,
                          );
                          final favoriteId = model?.favoriteId;
                          final isFavorite = favoriteId != null;

                          return IconButton(
                            icon: Icon(
                              isFavorite ? Icons.favorite : Icons.favorite_border, 
                              color: isFavorite ? Colors.red : Colors.white,
                            ),
                            onPressed: () async {
                              if (!isLoggedIn) {
                                showCustomSnackbar(
                                  type: ToastType.error,
                                  message: "Please login to add to wishlist",
                                  context: context,
                                );
                                return;
                              }

                              if (isFavorite) {
                                final success = await FavoriteService.deleteFavorite(
                                  favoriteId: favoriteId,
                                  product: product,
                                  ref: ref,
                                );
                                if (success && context.mounted) {
                                  showCustomSnackbar(
                                    type: ToastType.success,
                                    message: "Removed from wishlist",
                                    context: context,
                                  );
                                }
                              } else {
                                final success = await FavoriteService.addToFavorite(
                                  product: product,
                                  ref: ref,
                                );
                                if (success && context.mounted) {
                                  showCustomSnackbar(
                                    type: ToastType.success,
                                    message: "Added to wishlist",
                                    context: context,
                                  );
                                }
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Text Details section
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Text(
                product.brand?.toUpperCase() ?? "",
                maxLines: 1,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 4),
              child: Text(
                product.name ?? "No Name",
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Consumer(
              builder: (context, ref, child) {
                final ratingAsync = ref.watch(avgRatingProvider(product.productid ?? ''));
                final double finalRating = ratingAsync.value ?? (product.rating ?? 0.0);
                
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  child: Row(
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        finalRating.toStringAsFixed(1),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
              child: Row(
                children: [
                  Text(
                    "${Constants.indianCurrency} ${product.offerprice ?? 0}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "₹ ${product.price ?? 0}",
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 14,
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      decoration: TextDecoration.lineThrough,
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
}
