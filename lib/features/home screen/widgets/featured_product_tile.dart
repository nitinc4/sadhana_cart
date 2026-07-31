import 'dart:developer';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/core/common%20repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common%20repo/favorite/fav_model_notifier.dart';
import 'package:sadhana_cart/core/common%20repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/common%20services/favorite/favorite_service.dart';
import 'package:sadhana_cart/core/constants/constants.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/image_loader.dart';
import 'package:sadhana_cart/core/skeletonizer/product_loader.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/rating/view%20model/rating_notifier.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class FeaturedProductTile extends ConsumerWidget {
  const FeaturedProductTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final prod = ref.watch(featuredProductsProvider);

    // Header background similar to RecommandedProductTile
    final headerBg = isDark
        ? LinearGradient(
      colors: [Colors.grey[900]!, Colors.grey[850]!],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    )
        : LinearGradient(
      colors: [
        theme.colorScheme.primary.withOpacity(0.80),
        theme.colorScheme.primary.withOpacity(0.40),
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: headerBg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.featuredProductsTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: theme.colorScheme.onPrimary.withOpacity(0.7),
                          width: 1.1,
                        ),
                        color: theme.colorScheme.onPrimary.withOpacity(0.07),
                      ),
                      child: Text(
                        AppLocalizations.of(context)!.hotDeals,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onPrimary,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: Icon(
                        Icons.refresh,
                        size: 18,
                        color: theme.colorScheme.onPrimary,
                      ),
                      onPressed: () {
                        ref.invalidate(featuredProductsProvider);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(
            height: size.height * 0.38,
            child: prod.when(
              data: (data) {
                if (data.isEmpty) {
                  return _buildEmptyState(context, theme);
                }

                return ListView.separated(
                  itemCount: data.length,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  separatorBuilder: (context, index) =>
                  const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final product = data[index];
                    return _buildProductCard(context, size, product, theme);
                  },
                );
              },
              loading: () => const Center(child: ProductLoader()),
              error: (error, _) => _buildErrorState(context, error, theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(
      BuildContext context,
      Size size,
      dynamic product,
      ThemeData theme,
      ) {
    final isDiscounted = (product.price ?? 0) > (product.offerprice ?? 0);
    final discountPercentage = isDiscounted
        ? (((product.price ?? 0) - (product.offerprice ?? 0)) /
        (product.price ?? 1) *
        100)
        .round()
        : 0;

    return GestureDetector(
      onTap: () {
        log(product.category!);
        navigateToProductDesignBasedOnCategory(
          context: context,
          categoryName: product.category!.toLowerCase(),
          product: product,
        );
      },
      child: Container(
        width: size.width * 0.45,
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(
                theme.brightness == Brightness.dark ? 0.18 : 0.08,
              ),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image + badges
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  child: Container(
                    height: size.height * 0.23,
                    width: double.infinity,
                    color: theme.colorScheme.background,
                    child: Builder(
                      builder: (ctx) {
                        final imageUrl =
                        (product.images?.isNotEmpty == true &&
                            product
                                .images![0]
                                .toString()
                                .trim()
                                .isNotEmpty)
                            ? product.images![0].toString()
                            : null;

                        if (imageUrl == null) {
                          return const ImageLoader();
                        }

                        return CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.contain,
                          errorWidget: (context, _, __) =>
                          const ImageLoader(),
                          placeholder: (context, url) => Container(
                            color: theme.colorScheme.surface,
                            child: const Center(
                              child: Loader(size: 28),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (isDiscounted && discountPercentage > 0)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            theme.colorScheme.primary.withOpacity(0.8),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color:
                            theme.colorScheme.primary.withOpacity(0.22),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        '$discountPercentage% ${AppLocalizations.of(context)!.offLabel}',
                        style: TextStyle(
                          color: theme.colorScheme.onPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),

                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.black26,
                      shape: BoxShape.circle,
                    ),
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
                            size: 18,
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
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(6),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),

            // Text + price + discount bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name ?? "",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  Consumer(
                    builder: (context, ref, child) {
                      final ratingAsync = ref.watch(avgRatingProvider(product.productid ?? ''));
                      final double finalRating = ratingAsync.value ?? (product.rating ?? 0.0);
                      
                      return Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 14),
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
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        "${Constants.indianCurrency} ${product.offerprice}",
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (isDiscounted)
                        Text(
                          "₹ ${product.price ?? 0}",
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: theme.colorScheme.onSurface
                                .withOpacity(0.6),
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                   // Match RecommandedProductTile: subtle 4px progress bar shown for any discount
                   if (isDiscounted && discountPercentage > 0)
                     Container(
                       width: double.infinity,
                       height: 4,
                       decoration: BoxDecoration(
                         color: theme.colorScheme.onSurface.withOpacity(0.06),
                         borderRadius: BorderRadius.circular(2),
                       ),
                       child: FractionallySizedBox(
                         alignment: Alignment.centerLeft,
                         widthFactor: (discountPercentage / 100).clamp(0.0, 1.0),
                         child: Container(
                           decoration: BoxDecoration(
                             gradient: LinearGradient(
                               colors: [
                                 theme.colorScheme.primary,
                                 theme.colorScheme.primary.withOpacity(0.8),
                               ],
                             ),
                             borderRadius: BorderRadius.circular(2),
                           ),
                         ),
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

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: 80,
            color: theme.colorScheme.primary.withOpacity(
              isDark ? 0.18 : 0.25,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context)!.noFeaturedProducts,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withOpacity(0.85),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            AppLocalizations.of(context)!.checkBackSoon,
            style: TextStyle(
              fontSize: 14,
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(
      BuildContext context,
      dynamic error,
      ThemeData theme,
      ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 32,
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.unableToLoadProducts,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color:
                theme.colorScheme.onSurface.withOpacity(0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
