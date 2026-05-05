import 'dart:developer';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/core/constants/constants.dart';
import 'package:sadhana_cart/core/helper/cache_manager_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/image_loader.dart';

class RecentlyViewedProducts extends ConsumerWidget {
  const RecentlyViewedProducts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the StateNotifier which tracks current recently viewed products
    final recentlyViewedIds = ref.watch(userRecentlyViewedNotifierProvider);
    final allProducts = ref.watch(productProvider);
    final theme = Theme.of(context);

    // Filter products that are in recently viewed list, keeping order, up to 30
    final recentlyViewedProducts = <String, int>{};
    for (var i = 0; i < recentlyViewedIds.length && i < 30; i++) {
      recentlyViewedProducts[recentlyViewedIds[i]] = i;
    }

    final filteredProducts = allProducts
        .where((p) => recentlyViewedProducts.containsKey(p.productid))
        .toList();

    // Sort by order in recently viewed list
    filteredProducts.sort((a, b) {
      final aIndex = recentlyViewedProducts[a.productid] ?? 999;
      final bIndex = recentlyViewedProducts[b.productid] ?? 999;
      return aIndex.compareTo(bIndex);
    });

    // If no recently viewed products, return empty sliver
    if (filteredProducts.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    log('RecentlyViewedProducts: Displaying ${filteredProducts.length} recently viewed items from ${recentlyViewedIds.length} tracked');

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'Recently Viewed',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          // Horizontal scrollable list
          SizedBox(
            height: 200,
            child: filteredProducts.isEmpty
                ? const SizedBox.shrink()
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = filteredProducts[index];
                      final image = product.images?.isNotEmpty == true
                          ? product.images![0]
                          : '';
                      final price = product.offerprice ?? product.price ?? 0;

                      return GestureDetector(
                        onTap: () {
                          log('RecentlyViewedProducts: Tapped on ${product.name}');
                          navigateToProductDesignBasedOnCategory(
                            context: context,
                            categoryName:
                                (product.category ?? 'other').toLowerCase(),
                            product: product,
                          );
                        },
                        child: Container(
                          width: 140,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: theme.shadowColor.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Image section
                              Expanded(
                                flex: 3,
                                child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(12),
                                  ),
                                  child: CachedNetworkImage(
                                    imageUrl: image,
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                    placeholder: (context, url) =>
                                        const ImageLoader(),
                                    errorWidget: (context, url, error) =>
                                        const ImageLoader(),
                                    cacheManager: CustomCacheManager.cacheManager,
                                  ),
                                ),
                              ),
                              // Content section
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Product name
                                      Text(
                                        product.name ?? 'Product',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 12,
                                        ),
                                      ),
                                      // Price
                                      Text(
                                        '${Constants.indianCurrency}$price',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.primary,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

