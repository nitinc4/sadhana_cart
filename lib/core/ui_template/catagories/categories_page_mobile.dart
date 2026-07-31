import 'dart:developer';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:collection/collection.dart';

import 'package:sadhana_cart/core/common repo/category/category_notifier.dart';
import 'package:sadhana_cart/core/common repo/product/category_products_notifier.dart'; // ✅ New Import
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/common repo/subcategory/subcategory_notifier.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/themes/app_themes.dart';
import 'package:sadhana_cart/core/skeletonizer/product_grid_loader.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/features/home%20screen/model/custom_home_page_drawer.dart';
import 'package:sadhana_cart/core/common repo/favorite/fav_model_notifier.dart';
import 'package:sadhana_cart/core/common services/favorite/favorite_service.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/features/rating/view model/rating_notifier.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';

class CategoriesPageMobile extends ConsumerStatefulWidget {
  const CategoriesPageMobile({super.key});

  @override
  ConsumerState<CategoriesPageMobile> createState() =>
      _CategoriesPageMobileState();
}

class _CategoriesPageMobileState extends ConsumerState<CategoriesPageMobile> {
  String? selectedCategory;
  String? selectedSubcategoryId; // null means show all products for the category
  final ScrollController _scrollController = ScrollController(); // ✅ Added Controller

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onProductScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onProductScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (selectedCategory != null && selectedSubcategoryId == null) {
        ref.read(categoryProductProvider(selectedCategory!).notifier).fetchProducts();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final categoriesAsync = ref.watch(categoryAsyncProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      drawer: const CustomHomePageDrawer(),
      appBar: AppBar(
        title: Text(
          selectedCategory ??
              AppLocalizations.of(context)?.discoverTitle ??
              'Categories',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColor.primaryColor,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: AppThemes.getBackgroundGradient(context),
        child: categoriesAsync.when(
          data: (categories) {
            if (categories.isEmpty) {
              return Center(
                child: Text(
                  AppLocalizations.of(context)?.noCategories ??
                      'No categories',
                ),
              );
            }

            selectedCategory ??= categories.first.name.toString();

            return Row(
              children: [
                /// LEFT – CATEGORY LIST (Fixed width with uniform sizing)
                SizedBox(
                  width: size.width * 0.26,
                  child: _buildLeftCategoriesList(categories, theme),
                ),

                /// RIGHT – SUBCATEGORIES + PRODUCTS
                Expanded(
                  child: _buildProducts(
                    selectedCategory!.toString(),
                    size,
                    theme,
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: Loader(size: 28)),
          error: (e, _) => Center(child: Text(e.toString())),
        ),
      ),
    );
  }

  /// LEFT CATEGORY LIST - FIXED UNIFORM SIZING
  Widget _buildLeftCategoriesList(List categories, ThemeData theme) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final cat = categories[index];
        final bool isSelected = selectedCategory == cat.name.toString();

        return GestureDetector(
          onTap: () => setState(() {
            selectedCategory = cat.name.toString();
            selectedSubcategoryId = null; // reset subcategory selection when category changes
          }),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            height: 100, // FIXED HEIGHT FOR UNIFORM SIZE
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                /// FIXED SIZE IMAGE CONTAINER
                Expanded(
                  flex: 3,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : Colors.transparent,
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor.withOpacity(0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: CachedNetworkImage(
                        imageUrl: cat.image.toString(),
                        fit: BoxFit.cover, // Changed to cover for uniform aspect
                        width: double.infinity,
                        height: double.infinity,
                        placeholder: (context, url) => Container(
                          color: theme.colorScheme.surfaceVariant,
                          child: const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: Loader(size: 18),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: theme.colorScheme.surfaceVariant,
                          child: const Icon(Icons.category, size: 32),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                /// TEXT WITH FIXED HEIGHT
                Expanded(
                  flex: 1,
                  child: Text(
                    cat.name.toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurface.withOpacity(0.8),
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

  /// PRODUCTS GRID
  Widget _buildProducts(String categoryName, Size size, ThemeData theme) {
    // First load subcategories for the selected category. If subcategories exist
    // show them as a horizontal chip list and fetch products for the selected
    // subcategory. If no subcategories or none selected, fall back to productsByCategory.

    final subcatsAsync = ref.watch(subcategoryAsync(categoryName));

    return subcatsAsync.when(
      data: (subcats) {
        // If there are no subcategories, show category products directly
        if (subcats.isEmpty) {
          final productsAsync = ref.watch(productsByCategoryProvider(categoryName));
          return productsAsync.when(
            data: (products) {
              log('CategoriesPageMobile: productsByCategory returned ${products.length} items for category="$categoryName"');
              return GridView.builder(
                 padding: const EdgeInsets.all(16),
                 gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                   crossAxisCount: 2,
                   mainAxisExtent: 240,
                   crossAxisSpacing: 16,
                   mainAxisSpacing: 16,
                   childAspectRatio: 0.75,
                 ),
                 itemCount: products.length,
                 itemBuilder: (context, index) =>
                     _buildProductCard(products[index], categoryName, theme),
               );
            },
                  loading: () => GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent: 240,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: 4,
                    itemBuilder: (context, index) => const ProductGridLoader(),
                  ),
             error: (e, _) => Center(child: Text(e.toString())),
           );
         }

        // There are subcategories — show a small UI: chips on top + products below
        log('CategoriesPageMobile: Found ${subcats.length} subcategories for category="$categoryName"');
        return Column(
          children: [
            // Subcategory chips header
            Container(
              color: theme.colorScheme.surface.withOpacity(0.5),
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    // "All" chip
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: selectedSubcategoryId == null,
                        onSelected: (_) {
                          log('CategoriesPageMobile: Selected "All" subcategories');
                          setState(() {
                            selectedSubcategoryId = null;
                          });
                        },
                      ),
                    ),
                    // Subcategory chips
                    ...List.generate(subcats.length, (index) {
                      final s = subcats[index];
                      final isSelected = selectedSubcategoryId == s.id;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: ChoiceChip(
                          label: Text(s.name),
                          selected: isSelected,
                          onSelected: (_) {
                            log('CategoriesPageMobile: Selected subcategory id=${s.id}, name=${s.name}');
                            setState(() {
                              selectedSubcategoryId = s.id;
                            });
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            // Products grid based on selection
            Expanded(
              child: Builder(builder: (context) {
                if (selectedSubcategoryId != null && selectedSubcategoryId!.isNotEmpty) {
                  // Find the selected subcategory
                  final selectedSubcat = subcats.firstWhereOrNull(
                    (s) => s.id == selectedSubcategoryId,
                  );

                  if (selectedSubcat == null) {
                    log('CategoriesPageMobile: Selected subcategory id=$selectedSubcategoryId not found in list');
                    return const Center(child: Text('Subcategory not found'));
                  }

                  log('CategoriesPageMobile: Selected subcategory id=$selectedSubcategoryId, name=${selectedSubcat.name}');
                  final subKey = '${selectedSubcategoryId!}||${selectedSubcat.name}';
                  log('CategoriesPageMobile: subKey=$subKey');
                  final providerKey = '$categoryName|$subKey';

                  final asyncProducts = ref.watch(productByCategoryAndSubcategoryProvider(providerKey));
                  return asyncProducts.when(
                    data: (list) {
                      log('CategoriesPageMobile: productByCategoryAndSubcategory returned ${list.length} items for category="$categoryName", subcategoryId="$selectedSubcategoryId"');
                      return list.isEmpty
                          ? const Center(child: Text('No products found for this subcategory'))
                          : GridView.builder(
                              padding: const EdgeInsets.all(16),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisExtent: 240,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                                childAspectRatio: 0.75,
                              ),
                              itemCount: list.length,
                              itemBuilder: (context, index) => _buildProductCard(list[index], categoryName, theme),
                            );
                    },
                    loading: () => GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisExtent: 240,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.75,
                      ),
                      itemCount: 4,
                      itemBuilder: (context, index) => const ProductGridLoader(),
                    ),
                    error: (e, _) => Center(child: Text('Error: $e')),
                  );
                }

                // No subcategory selected -> show paginated category products
                log('CategoriesPageMobile: No subcategory selected, showing paginated products for category="$categoryName"');
                final categoryState = ref.watch(categoryProductProvider(categoryName));
                
                if (categoryState.products.isEmpty && categoryState.isLoading) {
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent: 240,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: 4,
                    itemBuilder: (context, index) => const ProductGridLoader(),
                  );
                }

                if (categoryState.products.isEmpty && !categoryState.isLoading) {
                   return const Center(child: Text('No products found'));
                }

                return GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisExtent: 240,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: categoryState.products.length + (categoryState.isLoading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == categoryState.products.length) {
                        return const Center(child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(),
                        ));
                      }
                      return _buildProductCard(categoryState.products[index], categoryName, theme);
                    },
                );
              }),
            ),
          ],
        );
      },
      loading: () => const Center(child: Loader(size: 28)),
      error: (e, _) => Center(child: Text(e.toString())),
    );
  }

  /// PRODUCT CARD - FIXED LAYOUT TO PREVENT OVERFLOW
  Widget _buildProductCard(
      ProductModel product, String categoryName, ThemeData theme) {
    final image = product.images != null && product.images!.isNotEmpty
        ? product.images!.first
        : "";
    final price = product.offerprice ?? product.price ?? 0;

    return GestureDetector(
      onTap: () {
        log("Opening ${product.name}");
        navigateToProductDesignBasedOnCategory(
          context: context,
          categoryName: (product.category ?? categoryName).toLowerCase(),
          product: product,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            /// FIXED IMAGE SECTION (40% of card height)
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: image,
                      fit: BoxFit.cover, // Changed to cover for consistency
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: (context, url) => Container(
                        color: theme.colorScheme.surfaceVariant,
                        child: const Center(
                          child: SizedBox(
                            width: 32,
                            height: 32,
                            child: Loader(size: 28),
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: theme.colorScheme.surfaceVariant,
                        child: const Icon(Icons.image_not_supported, size: 48),
                      ),
                    ),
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
                              color: isFavorite ? Colors.red : Colors.grey.shade400,
                              size: 20,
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
            /// CONTENT SECTION WITH FLEXIBLE SPACING
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// PRODUCT NAME WITH MAX LINES
                    Expanded(
                      child: Text(
                        product.name.toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          height: 1.2, // Fixed line height
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Consumer(
                      builder: (context, ref, child) {
                        final ratingAsync = ref.watch(avgRatingProvider(product.productid ?? ''));
                        final double finalRating = ratingAsync.value ?? (product.rating ?? 0.0);
                        
                        return Row(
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
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    /// PRICE
                    Text(
                      "₹${price.toStringAsFixed(0)}",
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
