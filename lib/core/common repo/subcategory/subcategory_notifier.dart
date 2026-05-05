import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/subcategory/subcategory_model.dart';
import 'package:sadhana_cart/core/common repo/subcategory/subcategory_state.dart';
import 'package:sadhana_cart/core/common services/subcategory/subcategory_service.dart';

/// Async provider for ALL subcategories (used for cross-referencing images)
final allSubcategoriesProvider = FutureProvider.autoDispose<List<SubcategoryModel>>((ref) async {
  return await SubcategoryService.fetchSubcategory();
});

/// Async provider (used by UI)
final subcategoryAsync =
FutureProvider.autoDispose.family<List<SubcategoryModel>, String>(
      (ref, category) async {
    return await SubcategoryService.fetchSubcategoryByCategoryName(
      category: category,
    );
  },
);

/// StateNotifier (optional, only if you need manual state control)
final subcategoryProvider =
StateNotifierProvider.autoDispose<SubcategoryNotifier, SubcategoryState>(
      (ref) => SubcategoryNotifier(),
);

class SubcategoryNotifier extends StateNotifier<SubcategoryState> {
  SubcategoryNotifier() : super(SubcategoryState.initial());

  Future<List<SubcategoryModel>> fetchSubcategoryByCategoryName({
    required String categoryName,
  }) async {
    try {
      state = state.copyWith(
        isLoading: true,
        error: null,
        subcategory: [],
      );

      final data =
      await SubcategoryService.fetchSubcategoryByCategoryName(
        category: categoryName,
      );

      state = state.copyWith(
        isLoading: false,
        subcategory: data,
        error: null,
      );

      return data;
    } catch (e) {
      state = state.copyWith(   // ✅ FIXED (you missed this)
        isLoading: false,
        error: e.toString(),
        subcategory: [],
      );
      return [];
    }
  }
}
