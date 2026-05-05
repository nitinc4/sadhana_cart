import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/category/ategory_product_state.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';

final productRef = FirebaseFirestore.instance.collection('products');

List<ProductModel> _safeMapDocs(List<QueryDocumentSnapshot> docs) {
  final List<ProductModel> out = [];
  for (final d in docs) {
    try {
      final data = d.data() as Map<String, dynamic>;
      final p = ProductModel.fromMap(data);
      out.add(p);
    } catch (e, st) {
      log('Failed to parse product doc ${d.id}: $e');
      log(st.toString());
      // skip this doc
    }
  }
  return out;
}

class CategoryProductNotifier extends StateNotifier<CategoryProductState> {
  CategoryProductNotifier(this.category)
      : super(CategoryProductState.initial()) {
    fetchProducts();
  }

  final String category;

  final List<ProductModel> _allProducts = [];
  DocumentSnapshot? lastDoc;
  bool hasMore = true;

  // Use the simple 'category' field only — keep queries simple and deterministic.

  Future<void> fetchProducts() async {
    if (!mounted) return;
    if (!hasMore || state.isLoading) return;

    try {
      state = state.copyWith(isLoading: true);

      final String queryValue = category.trim();
      log('Fetching products for category: "$queryValue" using simple field "category"');

      Query query = productRef
          .where('category', isEqualTo: queryValue)
          .orderBy(FieldPath.documentId, descending: true)
          .limit(20);

      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc!);
      }

      final querySnapshot = await query.get();

      log('Query returned ${querySnapshot.docs.length} docs');

      if (!mounted) return;

      // log for the successful primary query
      if (querySnapshot.docs.isNotEmpty) {
        lastDoc = querySnapshot.docs.last;
        final products = _safeMapDocs(querySnapshot.docs);
        _allProducts.addAll(products);

        state = state.copyWith(
          isLoading: false,
          products: List<ProductModel>.from(_allProducts),
        );
      } else {
        hasMore = false;
        state = state.copyWith(isLoading: false);
      }
    } catch (e, st) {
      log("Error fetching products: $e");
      log(st.toString());

      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void filter({required String query}) {
    if (!mounted) return;

    if (query.isEmpty) {
      state = state.copyWith(products: List<ProductModel>.from(_allProducts));
    } else {
      final q = query.toLowerCase();

      final filteredProducts = _allProducts.where((product) {
        final name = product.name ?? "";
        return name.toLowerCase().contains(q);
      }).toList();

      state = state.copyWith(products: filteredProducts);
    }
  }

  void refresh() {
    if (!mounted) return;

    _allProducts.clear();
    lastDoc = null;
    hasMore = true;

    state = state.copyWith(products: [], isLoading: false);

    fetchProducts();
  }
}

final categoryProductProvider = StateNotifierProvider.autoDispose
    .family<CategoryProductNotifier, CategoryProductState, String>(
      (ref, category) => CategoryProductNotifier(category),
);
