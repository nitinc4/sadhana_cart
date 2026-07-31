import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/brand/brand_notifier.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/features/home%20screen/view/brand_details_page.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class BrandsSection extends ConsumerWidget {
  const BrandsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rawBrands = ref.watch(brandProvider);
    final theme = Theme.of(context);
    
    if (rawBrands.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }

    // Filter out duplicates (case-insensitive)
    final uniqueBrandsMap = <String, dynamic>{};
    for (final b in rawBrands) {
      if (b.name.trim().isNotEmpty) {
        uniqueBrandsMap.putIfAbsent(b.name.trim().toLowerCase(), () => b);
      }
    }
    
    final brands = uniqueBrandsMap.values.toList()..sort((a, b) => a.name.compareTo(b.name));

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              AppLocalizations.of(context)!.brands,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
          // Horizontal scrollable list
          SizedBox(
            height: 230,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: brands.length,
              itemBuilder: (context, index) {
                final brand = brands[index];
                return GestureDetector(
                  onTap: () {
                    navigateTo(
                      context: context,
                      screen: BrandDetailsPage(brandName: brand.name),
                    );
                  },
                  child: Container(
                    width: 165,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 12),
                        // Name
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            brand.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Logo
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.grey.shade100,
                          ),
                          child: ClipOval(
                            child: (brand.logoUrl.isNotEmpty)
                                ? Image.network(
                                    brand.logoUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, color: Colors.grey),
                                  )
                                : const Icon(Icons.branding_watermark, color: Colors.grey, size: 40),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Description
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              brand.description.isNotEmpty ? brand.description : "${AppLocalizations.of(context)!.exploreProductsFrom} ${brand.name}",
                              textAlign: TextAlign.center,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.grey.shade700,
                                fontSize: 11,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ),
                        // Divider
                        const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE)),
                        // Shop now button
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            AppLocalizations.of(context)!.shopNow,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF1976D2), // Blue color
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
