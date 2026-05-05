import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/product/product_notifier.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/all_products_tile.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';

class FilteredProductsPage extends ConsumerWidget {
  final String title;
  final String filterType;
  final String filterValue;

  const FilteredProductsPage({
    super.key,
    required this.title,
    required this.filterType,
    required this.filterValue,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    
    final asyncProducts = filterType == 'brand' 
        ? ref.watch(productsByBrandProvider(filterValue))
        : filterType == 'brand_subcategory'
            ? ref.watch(productsByBrandAndSubcategoryProvider(filterValue))
            : ref.watch(productsByGenderProvider(filterValue));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.primary,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(
          title,
          style: TextStyle(
            color: theme.colorScheme.onPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: asyncProducts.when(
        loading: () => const Center(child: Loader()),
        error: (error, stack) => Center(child: Text('Error: $error')),
        data: (filteredProducts) {
          if (filteredProducts.isEmpty) {
            return const Center(
              child: Text(
                "No products found",
                style: TextStyle(fontSize: 18),
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.all(16),
            child: GridView.builder(
              itemCount: filteredProducts.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.65,
              ),
              itemBuilder: (context, index) {
                return AllProductsTile(product: filteredProducts[index]);
              },
            ),
          );
        },
      ),
    );
  }
}
