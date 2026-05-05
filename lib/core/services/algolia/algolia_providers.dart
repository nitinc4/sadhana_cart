import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/core/services/algolia/algolia_service.dart';

/// Algolia Service Provider
final algoliaServiceProvider = Provider<AlgoliaService>((ref) {
  return AlgoliaService();
});

/// Algolia Search Results Provider
/// Usage: ref.watch(algoliaSearchProvider('laptop'))
final algoliaSearchProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, String>((ref, query) async {
  final algoliaService = ref.watch(algoliaServiceProvider);

  if (query.trim().isEmpty) {
    return [];
  }

  return await algoliaService.searchProducts(query);
});

/// Algolia Filtered Search Provider
/// Usage: ref.watch(algoliaFilteredSearchProvider((
///   query: 'laptop',
///   category: 'Electronics',
///   minPrice: 500,
///   maxPrice: 1500,
/// )))
class AlgoliaFilterParams {
  final String query;
  final String? category;
  final double? minPrice;
  final double? maxPrice;
  final String? brand;
  final int hitsPerPage;

  const AlgoliaFilterParams({
    required this.query,
    this.category,
    this.minPrice,
    this.maxPrice,
    this.brand,
    this.hitsPerPage = 20,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AlgoliaFilterParams &&
          runtimeType == other.runtimeType &&
          query == other.query &&
          category == other.category &&
          minPrice == other.minPrice &&
          maxPrice == other.maxPrice &&
          brand == other.brand &&
          hitsPerPage == other.hitsPerPage;

  @override
  int get hashCode =>
      query.hashCode ^
      category.hashCode ^
      minPrice.hashCode ^
      maxPrice.hashCode ^
      brand.hashCode ^
      hitsPerPage.hashCode;
}

final algoliaFilteredSearchProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, AlgoliaFilterParams>((ref, params) async {
  final algoliaService = ref.watch(algoliaServiceProvider);

  if (params.query.trim().isEmpty) {
    return [];
  }

  return await algoliaService.searchProductsWithFilters(
    params.query,
    category: params.category,
    minPrice: params.minPrice,
    maxPrice: params.maxPrice,
    brand: params.brand,
    hitsPerPage: params.hitsPerPage,
  );
});

/// Algolia Autocomplete Suggestions Provider
final algoliaAutocompleteSuggestionsProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, String>((ref, query) async {
  final algoliaService = ref.watch(algoliaServiceProvider);

  if (query.trim().isEmpty) {
    return [];
  }

  return await algoliaService.getAutocompleteProductSuggestions(query);
});

/// State to trigger indexing of products
final algoliaIndexingProvider = StateProvider<bool>((ref) => false);

