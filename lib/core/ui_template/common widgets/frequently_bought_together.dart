import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/core/common%20repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/constants/constants.dart';
import 'package:sadhana_cart/core/helper/cache_manager_helper.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/image_loader.dart';
import 'package:sadhana_cart/core/common%20repo/cart/cart_notifier.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';

class FrequentlyBoughtTogether extends ConsumerStatefulWidget {
  final ProductModel product;
  const FrequentlyBoughtTogether({super.key, required this.product});

  @override
  ConsumerState<FrequentlyBoughtTogether> createState() =>
      _FrequentlyBoughtTogetherState();
}

class _FrequentlyBoughtTogetherState
    extends ConsumerState<FrequentlyBoughtTogether> {
  List<ProductModel>? _randomProducts;
  List<bool> _selected = [];

  double _getTotalPrice() {
    if (_randomProducts == null) return 0;
    double total = 0;
    for (int i = 0; i < _randomProducts!.length; i++) {
      if (_selected[i]) {
        total += (_randomProducts![i].offerprice ?? _randomProducts![i].price ?? 0);
      }
    }
    return total;
  }

  int _getSelectedCount() {
    return _selected.where((s) => s).length;
  }

  void _addSelectedToCart() async {
    final cartNotifier = ref.read(cartProvider.notifier);
    int addedCount = 0;
    for (int i = 0; i < _randomProducts!.length; i++) {
      if (_selected[i]) {
        await cartNotifier.addToCart(product: _randomProducts![i]);
        addedCount++;
      }
    }
    if (addedCount > 0 && mounted) {
      showCustomSnackbar(
        context: context,
        message: "Added $addedCount items to cart",
        type: ToastType.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allProducts = ref.watch(productProvider);

    if (_randomProducts == null && allProducts.isNotEmpty) {
      // 1. Current product is always the first one
      final List<ProductModel> productsList = [widget.product];

      // 2. Try to find other products in the same category
      var sameCategory = allProducts.where((p) => 
        p.category == widget.product.category && 
        p.productid != widget.product.productid
      ).toList();
      sameCategory.shuffle();

      // 3. If we don't have enough, fill with random products
      if (sameCategory.length < 2) {
        var otherProducts = allProducts.where((p) => 
          p.productid != widget.product.productid && 
          !sameCategory.contains(p)
        ).toList();
        otherProducts.shuffle();
        sameCategory.addAll(otherProducts);
      }

      // Add up to 2 related products
      productsList.addAll(sameCategory.take(2));
      
      _randomProducts = productsList;
      _selected = List.generate(_randomProducts!.length, (index) => true);
    }

    if (_randomProducts == null || _randomProducts!.length < 2) {
      return const SizedBox.shrink(); // Still loading or no products
    }

    final totalPrice = _getTotalPrice();
    final selectedCount = _getSelectedCount();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Frequently Bought Together',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          
          // The visual row with + signs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: List.generate(_randomProducts!.length * 2 - 1, (index) {
                if (index.isOdd) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '+',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  );
                }
                
                final productIndex = index ~/ 2;
                final product = _randomProducts![productIndex];
                final image = product.images?.isNotEmpty == true ? product.images![0] : '';
                
                return GestureDetector(
                  onTap: () {
                    if (productIndex != 0) {
                      navigateToProductDesignBasedOnCategory(
                        context: context,
                        categoryName: (product.category ?? 'other').toLowerCase(),
                        product: product,
                      );
                    }
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: theme.dividerColor),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: image,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const ImageLoader(),
                            errorWidget: (context, url, error) => const ImageLoader(),
                            cacheManager: CustomCacheManager.cacheManager,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // The checkboxes and details
          ...List.generate(_randomProducts!.length, (index) {
            final product = _randomProducts![index];
            final price = product.offerprice ?? product.price ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _selected[index],
                      onChanged: (val) {
                        setState(() {
                          _selected[index] = val ?? false;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name ?? 'Product',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: index == 0 ? FontWeight.bold : FontWeight.w500,
                            color: index == 0 ? theme.colorScheme.onSurface : theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${Constants.indianCurrency}$price',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.7),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 12),
          
          // Total price and Add to Cart button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Price:',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    '${Constants.indianCurrency}$totalPrice',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              ElevatedButton(
                onPressed: selectedCount > 0 ? _addSelectedToCart : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  'Add $selectedCount items to cart',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
