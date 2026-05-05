import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common repo/brand/brand_notifier.dart';
import 'package:sadhana_cart/core/common model/brand/brand_model.dart';
import 'package:sadhana_cart/core/common repo/subcategory/subcategory_notifier.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/features/home screen/widgets/all_products_tile.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:collection/collection.dart';

class BrandDetailsPage extends ConsumerStatefulWidget {
  final String brandName;

  const BrandDetailsPage({
    super.key,
    required this.brandName,
  });

  @override
  ConsumerState<BrandDetailsPage> createState() => _BrandDetailsPageState();
}

class _BrandDetailsPageState extends ConsumerState<BrandDetailsPage> {
  String selectedSubcategory = "All";

  @override
  Widget build(BuildContext context) {
    final rawBrands = ref.watch(brandProvider);
    final allSubcatsAsync = ref.watch(allSubcategoriesProvider);
    final allSubcats = allSubcatsAsync.valueOrNull ?? [];
    final productsAsync = ref.watch(productsByBrandProvider(widget.brandName));

    final theme = Theme.of(context);

    // Filter brand models that match this brand name (case-insensitive)
    final brandEntries = rawBrands
        .where((b) =>
            b.name.trim().toLowerCase() == widget.brandName.trim().toLowerCase())
        .toList();

    if (brandEntries.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.brandName)),
        body: const Center(child: Text("No details available for this brand.")),
      );
    }

    // Try to find an entry with a description and banner/logo
    final masterEntry = brandEntries.firstWhere(
      (b) =>
          b.description.isNotEmpty &&
          (b.bannerImage.isNotEmpty || b.logoUrl.isNotEmpty),
      orElse: () => brandEntries.first,
    );

    // Group unique subcategories
    final uniqueSubcategories = <String, BrandModel>{};
    for (final b in brandEntries) {
      if (b.subCategories.isNotEmpty) {
        for (final subName in b.subCategories) {
          final trimmed = subName.trim();
          if (trimmed.isNotEmpty &&
              !uniqueSubcategories.containsKey(trimmed.toLowerCase())) {
            uniqueSubcategories[trimmed.toLowerCase()] = BrandModel(
              id: b.id,
              name: b.name,
              logoUrl: b.logoUrl,
              description: b.description,
              categoryId: b.categoryId,
              subCategoryId: trimmed,
              bannerImage: b.bannerImage,
            );
          }
        }
      }

      final subNameStr = b.subCategoryId.trim();
      if (subNameStr.isNotEmpty &&
          !uniqueSubcategories.containsKey(subNameStr.toLowerCase())) {
        uniqueSubcategories[subNameStr.toLowerCase()] = b;
      }
    }

    final subcategoryList = uniqueSubcategories.values.toList()
      ..sort((a, b) => a.subCategoryId.compareTo(b.subCategoryId));

    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(allSubcategoriesProvider);
          ref.invalidate(productsByBrandProvider(widget.brandName));
          await ref.read(allSubcategoriesProvider.future);
          await ref.read(productsByBrandProvider(widget.brandName).future);
        },
        child: CustomScrollView(
          slivers: [
            // Banner
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              backgroundColor: theme.colorScheme.primary,
              iconTheme: const IconThemeData(color: Colors.white),
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  widget.brandName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                          color: Colors.black54,
                          blurRadius: 4,
                          offset: Offset(0, 1))
                    ],
                  ),
                ),
                background: masterEntry.bannerImage.isNotEmpty
                    ? Image.network(
                        masterEntry.bannerImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Container(color: theme.colorScheme.primaryContainer),
                      )
                    : masterEntry.logoUrl.isNotEmpty
                        ? Image.network(
                            masterEntry.logoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                                color: theme.colorScheme.primaryContainer),
                          )
                        : Container(color: theme.colorScheme.primaryContainer),
              ),
            ),

          // Description
          if (masterEntry.description.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  masterEntry.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade800,
                    height: 1.5,
                  ),
                ),
              ),
            ),

          // Horizontal Subcategories
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                
                const SizedBox(height: 12),
                SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: subcategoryList.length + 1,
                    itemBuilder: (context, index) {
                      final isAll = index == 0;
                      final subName = isAll ? "All" : subcategoryList[index - 1].subCategoryId;
                      final isSelected = selectedSubcategory == subName;
                      
                      String displayImage = "";
                      if (!isAll) {
                        final matchedSubcat = allSubcats.firstWhereOrNull(
                          (s) => s.name.trim().toLowerCase() == subName.trim().toLowerCase() && s.image != null && s.image!.isNotEmpty
                        ) ?? allSubcats.firstWhereOrNull(
                          (s) => s.name.trim().toLowerCase() == subName.trim().toLowerCase()
                        ) ?? allSubcats.firstWhereOrNull(
                          (s) => s.name.toLowerCase().contains(subName.toLowerCase()) && s.image != null && s.image!.isNotEmpty
                        );
                        
                        displayImage = (matchedSubcat != null && matchedSubcat.image != null && matchedSubcat.image!.isNotEmpty)
                            ? matchedSubcat.image!
                            : "";
                      }

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedSubcategory = subName;
                          });
                        },
                        child: Container(
                          width: 80,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          child: Column(
                            children: [
                              Container(
                                height: 60,
                                width: 60,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? theme.colorScheme.primary : Colors.grey.shade300,
                                    width: 2,
                                  ),
                                  color: Colors.white,
                                ),
                                child: ClipOval(
                                  child: isAll 
                                    ? Icon(Icons.apps, color: isSelected ? theme.colorScheme.primary : Colors.grey)
                                    : (displayImage.isNotEmpty 
                                        ? Image.network(displayImage, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image, color: Colors.grey))
                                        : const Icon(Icons.category, color: Colors.grey)),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? theme.colorScheme.primary : Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SliverToBoxAdapter(child: Divider(height: 32)),

          // Products Section Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                selectedSubcategory == "All" 
                    ? "All Products" 
                    : "$selectedSubcategory Products",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // Products Grid
          productsAsync.when(
            loading: () => const SliverToBoxAdapter(child: Center(child: Loader())),
            error: (err, stack) => SliverToBoxAdapter(child: Center(child: Text('Error: $err'))),
            data: (allProducts) {
              final filteredProducts = selectedSubcategory == "All"
                  ? allProducts
                  : allProducts.where((p) {
                      final pSub = p.subcategory?.trim().toLowerCase() ?? "";
                      final selectedSub = selectedSubcategory.trim().toLowerCase();
                      
                      // Exact match for subcategory field
                      return pSub == selectedSub;
                    }).toList();

              if (filteredProducts.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: Text("No products found in this category")),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.65,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return AllProductsTile(product: filteredProducts[index]);
                    },
                    childCount: filteredProducts.length,
                  ),
                ),
              );
            },
          ),
          
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    ),
    );
  }
}
