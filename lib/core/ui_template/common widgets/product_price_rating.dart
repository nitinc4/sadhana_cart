import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_rating/flutter_rating.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/core/constants/constants.dart';
import 'package:sadhana_cart/core/skeletonizer/rating_star_loader.dart';
import 'package:sadhana_cart/features/rating/view%20model/rating_notifier.dart';

class ProductPriceRating extends StatelessWidget {
  final ProductModel product;
  const ProductPriceRating({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),

        if (product.brand != null && product.brand!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              product.brand!.toUpperCase(),
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            product.name ?? '',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        const SizedBox(height: 10),

        // Rating & Price
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Consumer(
                builder: (context, ref, child) {
                  final ratingAsync = ref.watch(
                    avgRatingProvider(product.productid ?? ''),
                  );
                  return ratingAsync.when(
                    data: (rating) {
                      return StarRating(
                        mainAxisAlignment: MainAxisAlignment.start,
                        rating: (rating).toDouble(),
                        color: theme.colorScheme.secondary, // theme-aware
                        size: 25.0,
                        onRatingChanged: (value) {
                          log(value.toString());
                        },
                      );
                    },
                    error: (e, s) => const Text('error'),
                    loading: () => const RatingStarLoader(),
                  );
                },
              ),
              Row(
                children: [
                  Text(
                    "${Constants.indianCurrency} ${product.offerprice}",
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "₹ ${product.price ?? 0}", // Original Price
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}
