import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/cart/cart_model.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/core/common%20model/product/size_variant.dart';
import 'package:sadhana_cart/core/common%20repo/cart/cart_notifier.dart';
import 'package:sadhana_cart/core/constants/constants.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/extension_helper.dart';

class CartTile extends ConsumerWidget {
  final ProductModel product;
  final CartModel cart;
  final num priceForItem;
  final SizeVariant? selectedSize;
  const CartTile({
    super.key,
    required this.product,
    required this.cart,
    required this.priceForItem,
    this.selectedSize,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Size size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = theme.colorScheme.surface;
    final bg = theme.colorScheme.background;
    final onSurface = theme.colorScheme.onSurface;
    final shadow = theme.shadowColor;
    return GestureDetector(
      onTap: () {
        log("Product tapped: ${product.productid}");
        log("Product category: ${product.category}");
        navigateToProductDesignBasedOnCategory(
          context: context,
          categoryName: product.category ?? '',
          product: product,
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        padding: const EdgeInsets.all(10),
        height: size.height * 0.19,
        width: size.width,
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: shadow.withOpacity(isDark ? 0.32 : 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Product Image
            Container(
              width: size.width * 0.3,
              height: size.height * 0.17,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: bg,
                image: (product.images != null && product.images!.isNotEmpty)
                    ? DecorationImage(
                        image: ExtensionHelper.getImageProvider(product.images!.first),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: (product.images == null || product.images!.isEmpty)
                  ? Center(
                      child: Icon(Icons.image_not_supported, size: 40, color: onSurface.withOpacity(0.5)),
                    )
                  : null,
            ),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16, fontWeight: FontWeight.bold, color: onSurface),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          "${Constants.indianCurrency} ${priceForItem.toStringAsFixed(2)}",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18, fontWeight: FontWeight.bold, color: onSurface),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "₹ ${product.price ?? 0}", // Original Price
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14, color: onSurface.withOpacity(0.65), decoration: TextDecoration.lineThrough),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    if (selectedSize != null &&
                        selectedSize!.size.isNotEmpty &&
                        selectedSize!.size != "nan")
                      Text(
                        "Size: ${selectedSize!.size}",
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14, color: onSurface.withOpacity(0.7)),
                      ),
                    const Spacer(),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Quantity adjuster
                        _quantityContainer(context: context, size: size, quantity: cart.quantity, cart: cart),
                        IconButton(
                          onPressed: () async {
                            ref
                                .read(cartProvider.notifier)
                                .removeFromCart(cartId: cart.cartId);
                          },
                          icon: Icon(Icons.delete, color: theme.colorScheme.error),
                        ),
                      ],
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

  Widget _quantityContainer({
    required BuildContext context,
    required Size size,
    required int quantity,
    required CartModel cart,
  }) {
    final theme = Theme.of(context);
    final iconColor = theme.colorScheme.onSurface.withOpacity(0.65);

    return Consumer(
      builder: (context, ref, child) {
        return Container(
          height: size.height * 0.04,
          width: size.width * 0.3,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: theme.dividerColor.withOpacity(0.9), width: 1.2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Expanded(
                child: IconButton(
                  onPressed: () {
                    ref
                        .read(cartProvider.notifier)
                        .decreaseQuantity(cart: cart);
                  },
                  icon: Icon(Icons.remove, size: 18),
                  color: iconColor,
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ),
              Text(
                "$quantity",
                style: TextStyle(
                  color: iconColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Expanded(
                child: IconButton(
                  onPressed: () {
                    ref
                        .read(cartProvider.notifier)
                        .increaseQuantity(cart: cart);
                  },
                  icon: Icon(Icons.add, size: 18),
                  color: iconColor,
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
