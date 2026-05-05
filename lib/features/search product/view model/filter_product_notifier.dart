import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common services/product/product_service.dart';
import 'package:sadhana_cart/features/search product/model/product_filter.dart';

final productFilterProvider = StateProvider<ProductFilter>(
      (ref) => const ProductFilter(), // or ProductFilter.empty if you prefer
);

final filterProductsProvider =
StateNotifierProvider<FilteredProductsNotifier, AsyncValue<List<ProductModel>>>(
      (ref) => FilteredProductsNotifier(),
);

class FilteredProductsNotifier
    extends StateNotifier<AsyncValue<List<ProductModel>>> {
  FilteredProductsNotifier() : super(const AsyncValue.loading());

  List<ProductModel> _products = [];
  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  Future<void> loadProducts(ProductFilter filter, {bool reset = false}) async {
    if (_isLoadingMore) return;

    if (reset) {
      _products = [];
      _lastDocument = null;
      _hasMore = true;
      state = const AsyncValue.loading();
    }
    if (!_hasMore) return;

    _isLoadingMore = true;
    try {
      log("🔍 Loading products with filter: ${filter.toString()}");
      final result = await ProductService.filterProductsByQuery(
        name: null, // you still do name filter in Dart below
        category: filter.category,
        gender: filter.gender,
        brand: filter.brand,
        size: filter.size,
        minPrice: (filter.minPrice ?? 0).toDouble(),
        maxPrice: (filter.maxPrice ?? double.infinity).toDouble(),
        minRating: filter.minRating,
        minDiscount: filter.minDiscount,
        startAfterDoc: _lastDocument,
        limit: 20,
      );

      final fetched = result.products;
      final lastDoc = result.lastDocument;

      if (fetched.length < 20) _hasMore = false;
      if (fetched.isNotEmpty) _lastDocument = lastDoc;

      List<ProductModel> finalList;
      if (filter.name != null && filter.name!.isNotEmpty) {
        final queryLower = filter.name!.toLowerCase();
        finalList = fetched.where((p) {
          return (p.name ?? '').toLowerCase().contains(queryLower);
        }).toList();
      } else {
        finalList = fetched;
      }

      _products = [..._products, ...finalList];
      state = AsyncValue.data([..._products]);
      log("✅ Products loaded: ${_products.length}, Has more: $_hasMore");
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    } finally {
      _isLoadingMore = false;
    }
  }

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;
}
