import 'package:flutter/material.dart';
import 'package:sadhana_cart/features/favorites/widgets/favorite_product_tile.dart';

class FavoritePageMobile extends StatelessWidget {
  const FavoritePageMobile({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "My Wishlist",
          style: TextStyle(
            color: theme.colorScheme.onPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: const [Expanded(child: FavoriteProductTile())]),
      ),
    );
  }
}
