import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/product/category_products_notifier.dart';
import 'package:sadhana_cart/core/helper/storage_key.dart';
import 'package:sadhana_cart/core/skeletonizer/product_grid_loader.dart';
import 'package:sadhana_cart/core/widgets/custom_search_field.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common repo/subcategory/subcategory_notifier.dart';
import 'package:sadhana_cart/features/sub category/widget/subcategory_tile.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/features/home screen/widgets/all_products_tile.dart';

class SubcategoryPage extends ConsumerStatefulWidget {
  final String categoryName;
  const SubcategoryPage({super.key, required this.categoryName});

  @override
  ConsumerState<SubcategoryPage> createState() => _SubcategoryPageState();
}

class _SubcategoryPageState extends ConsumerState<SubcategoryPage> {
  final ScrollController scrollController = ScrollController();
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();


    // Pagination
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
          scrollController.position.maxScrollExtent - 200) {
        ref
            .read(categoryProductProvider(widget.categoryName).notifier)
            .fetchProducts();
      }
    });

    searchController.addListener(() {
      ref
          .read(categoryProductProvider(widget.categoryName).notifier)
          .filter(query: searchController.text.trim());
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // watch selected subcategory index
    final selectedIndex = ref.watch(subCategorySelected);
    final productsState = ref.watch(categoryProductProvider(widget.categoryName));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.primary,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.colorScheme.onPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(
          widget.categoryName,
          style: TextStyle(
            color: theme.colorScheme.onPrimary,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CustomSearchBar(
              controller: searchController,
              hintText: "Search...",
            ),
            const SizedBox(height: 12),
            // Subcategory horizontal list
            SubcategoryTile(categoryName: widget.categoryName),
            const SizedBox(height: 12),
            Expanded(
              child: Builder(
                builder: (context) {
                  // If a subcategory is selected (index >=0), show products by subcategory
                  if (selectedIndex >= 0) {
                    // Watch the async provider to fetch subcategories for this specific category
                    final subcategoriesAsync = ref.watch(subcategoryAsync(widget.categoryName));

                    return subcategoriesAsync.when(
                      data: (subcategories) {
                        // Safety: ensure selectedIndex is within bounds
                        if (selectedIndex >= subcategories.length) {
                          // Selected index is stale or invalid — treat as 'All'
                          final products = productsState;

                          if (products.isLoading && products.products.isEmpty) {
                            return GridView.builder(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 16,
                                    mainAxisSpacing: 16,
                                    childAspectRatio: 0.65,
                                  ),
                              itemCount: 8,
                              itemBuilder: (context, index) {
                                return const ProductGridLoader();
                              },
                            );
                          }

                          if (!products.isLoading && products.products.isEmpty) {
                            if (products.error != null && products.error!.isNotEmpty) {
                              return Center(
                                child: Text(
                                  'Error loading products: ${products.error}',
                                  style: const TextStyle(fontSize: 16, color: Colors.red),
                                ),
                              );
                            }
                            return const Center(
                              child: Text(
                                "No products found",
                                style: TextStyle(fontSize: 18),
                              ),
                            );
                          }

                          return GridView.builder(
                            key: PageStorageKey(
                              "${StorageKey.productsByCategoryKey}${widget.categoryName}",
                            ),
                            controller: scrollController,
                            itemCount:
                                products.products.length + (products.isLoading ? 1 : 0),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                  childAspectRatio: 0.65,
                                ),
                            itemBuilder: (context, index) {
                              if (index == products.products.length) {
                                return const ProductGridLoader();
                              }
                              final ProductModel product = products.products[index];
                              return AllProductsTile(product: product);
                            },
                          );
                        } else {
                          final sub = subcategories[selectedIndex];
                          // Pass both id and name as composite key so service can try both
                          final subId = (sub.id).trim();
                          final subName = (sub.name).trim();
                          // Composite key format: 'id||name' allows service to try subcategoryId first, then name
                          final subKey = '$subId||$subName';
                          final providerKey = '${widget.categoryName}|$subKey';
                          final asyncProducts = ref.watch(productByCategoryAndSubcategoryProvider(providerKey));

                      return asyncProducts.when(
                        data: (list) {
                          if (list.isEmpty) {
                            return const Center(
                              child: Text(
                                "No products found",
                                style: TextStyle(fontSize: 18),
                              ),
                            );
                          }

                          return GridView.builder(
                            key: PageStorageKey('${StorageKey.productsByCategoryKey}${widget.categoryName}-sub-${sub.id}'),
                            controller: scrollController,
                            itemCount: list.length,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              childAspectRatio: 0.65,
                            ),
                            itemBuilder: (context, index) {
                              final ProductModel product = list[index];
                              return AllProductsTile(product: product);
                            },
                          );
                        },
                        loading: () => GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.65,
                          ),
                          itemCount: 8,
                          itemBuilder: (context, index) => const ProductGridLoader(),
                        ),
                        error: (e, st) => Center(child: Text('Error loading subcategory products: $e')),
                      );
                        }
                      },
                      loading: () => GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.65,
                        ),
                        itemCount: 8,
                        itemBuilder: (context, index) => const ProductGridLoader(),
                      ),
                      error: (e, st) => Center(child: Text('Error loading subcategories: $e')),
                    );
                  }

                  // No subcategory selected: previous behavior (category-based pagination)
                  final products = productsState;

                  if (products.isLoading && products.products.isEmpty) {
                    // loading
                    return GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.65,
                          ),
                      itemCount: 8,
                      itemBuilder: (context, index) {
                        return const ProductGridLoader();
                      },
                    );
                  }

                  if (!products.isLoading && products.products.isEmpty) {
                    // No products
                    if (products.error != null && products.error!.isNotEmpty) {
                      return Center(
                        child: Text(
                          'Error loading products: ${products.error}',
                          style: const TextStyle(fontSize: 16, color: Colors.red),
                        ),
                      );
                    }
                    return const Center(
                      child: Text(
                        "No products found",
                        style: TextStyle(fontSize: 18),
                      ),
                    );
                  }

                  //Products
                  return GridView.builder(
                    key: PageStorageKey(
                      "${StorageKey.productsByCategoryKey}${widget.categoryName}",
                    ),
                    controller: scrollController,
                    itemCount:
                        products.products.length + (products.isLoading ? 1 : 0),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.65,
                        ),
                    itemBuilder: (context, index) {
                      if (index == products.products.length) {
                        return const ProductGridLoader();
                      }
                      final ProductModel product = products.products[index];
                      return AllProductsTile(product: product);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }


}
