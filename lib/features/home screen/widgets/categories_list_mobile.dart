import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/category/category_notifier.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/features/sub%20category/view/subcategory_page.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sadhana_cart/core/helper/extension_helper.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';

class CategoriesListMobile extends ConsumerWidget {
  const CategoriesListMobile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(categoryAsyncProvider);
    final Size size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    return SizedBox(
      height: size.height * 0.1,
      width: size.width * 1,
      child: category.when(
        data: (data) {
          final category = data;
          return ListView.builder(
            itemCount: category.length,
            shrinkWrap: true,
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final cat = category[index];
              return Padding(
                padding: const EdgeInsets.only(right: 4.0),
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      height: size.height * 0.06,
                      width: size.width * 0.13,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(50),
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
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: GestureDetector(
                          onTap: () {
                            log('CategoriesListMobile: Tapped on category: ${cat.name}');
                            navigateTo(
                              context: context,
                              screen: SubcategoryPage(categoryName: cat.name.trim()),
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.colorScheme.surface,
                              image: (cat.image.isNotEmpty)
                                  ? DecorationImage(
                                      image: ExtensionHelper.getImageProvider(cat.image),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: (cat.image.isEmpty)
                                ? Icon(
                                    Icons.category_outlined,
                                    size: 20,
                                    color: theme.colorScheme.primary,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      cat.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
        error: (error, stackTrace) => const Center(
          child: Icon(Icons.error_outline, color: Colors.red),
        ),
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Loader(size: 30),
          ),
        ),
      ),
    );
  }
}
