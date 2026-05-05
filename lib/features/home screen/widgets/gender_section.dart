import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/features/home%20screen/view/filtered_products_page.dart';

class GenderSection extends ConsumerWidget {
  const GenderSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allProducts = ref.watch(productProvider);
    final theme = Theme.of(context);

    // Extract unique genders (case-insensitive)
    final uniqueGendersMap = <String, String>{};
    for (var p in allProducts) {
      if (p.gender != null && p.gender!.trim().isNotEmpty) {
        final g = p.gender!.trim();
        uniqueGendersMap.putIfAbsent(g.toLowerCase(), () => g);
      }
    }
    
    if (uniqueGendersMap.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    final genders = uniqueGendersMap.values.toList()..sort();

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'Gender',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          // Horizontal scrollable list
          SizedBox(
            height: 45,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: genders.length,
              itemBuilder: (context, index) {
                final gender = genders[index];
                return GestureDetector(
                  onTap: () {
                    navigateTo(
                      context: context,
                      screen: FilteredProductsPage(
                        title: gender,
                        filterType: 'gender',
                        filterValue: gender,
                      ),
                    );
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: theme.colorScheme.primary.withOpacity(0.3),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      gender,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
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
