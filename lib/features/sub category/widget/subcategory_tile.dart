import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/subcategory/subcategory_notifier.dart';

final subCategorySelected = StateProvider<int>((ref) => -1);

class SubcategoryTile extends ConsumerWidget {
  final String categoryName; // 🔥 NEW: Accept category name

  const SubcategoryTile({
    super.key,
    required this.categoryName, // 🔥 NEW: Required parameter
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Size size = MediaQuery.of(context).size;
    final subIndex = ref.watch(subCategorySelected);
    final theme = Theme.of(context);

    log('🔷 SubcategoryTile: Building for category="$categoryName"');

    // 🔥 Watch the async provider to fetch subcategories for this category
    final subcategoriesAsync = ref.watch(subcategoryAsync(categoryName));

    return subcategoriesAsync.when(
      data: (subcategories) {
        log('🔷 SubcategoryTile: Loaded ${subcategories.length} subcategories for "$categoryName"');

        return SizedBox(
          height: size.height * 0.06,
          width: size.width * 1,
          child: ListView.builder(
            itemCount: (1 + subcategories.length), // +1 for 'All'
            scrollDirection: Axis.horizontal,
            physics: const AlwaysScrollableScrollPhysics(),
            itemBuilder: (context, index) {
              // index 0 -> All
              final isAll = index == 0;
              final sub = isAll ? null : subcategories[index - 1];
              final isSelected = isAll ? (subIndex == -1) : (index - 1 == subIndex);
              final label = isAll ? 'All' : (sub?.name ?? '');

              return GestureDetector(
                onTap: () {
                  log('🔷 SubcategoryTile: Selected "$label" (index=${isAll ? -1 : (index - 1)})');
                  // set -1 for All, otherwise index of subcategory
                  ref.read(subCategorySelected.notifier).state =
                      isAll ? -1 : (index - 1);
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? theme.colorScheme.primary : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Center(
                    child: Text(
                      label,
                      style: TextStyle(
                        color: isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
      loading: () {
        log('🔷 SubcategoryTile: Loading subcategories for "$categoryName"...');
        return SizedBox(
          height: size.height * 0.06,
          child: const Center(child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )),
        );
      },
      error: (err, st) {
        log('❌ SubcategoryTile: Error loading subcategories for "$categoryName": $err');
        return SizedBox(
          height: size.height * 0.06,
          child: Center(child: Text('Error: $err')),
        );
      },
    );
  }
}
