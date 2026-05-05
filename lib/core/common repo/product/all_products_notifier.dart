import 'dart:async';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common services/product/product_service.dart';

final allProductsProvider =
StateNotifierProvider<AllProductsNotifier, List<ProductModel>>(
      (ref) => AllProductsNotifier(ref)..initializeProducts(),
);

class AllProductsNotifier extends StateNotifier<List<ProductModel>> {
  final Ref ref;
  AllProductsNotifier(this.ref) : super([]);

  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  bool _isLoading = false;
  final int _limit = 10;

  StreamSubscription<QuerySnapshot>? _productSubscription;

  void initializeProducts() {
    state = [];
    _lastDocument = null;
    _hasMore = true;
    _isLoading = false;
    _listenFirstPage();
  }

  /// 🔥 FIRST PAGE (uses documentId like ProductService)
  void _listenFirstPage() {
    final query = FirebaseFirestore.instance
        .collection(ProductService.products)
        .orderBy(FieldPath.documentId, descending: true)
        .limit(_limit);

    _productSubscription?.cancel();
    _productSubscription = query.snapshots().listen(
      _onSnapshot,
      onError: (err) => log('AllProductsNotifier stream error: $err'),
    );
  }

  /// 🔥 SNAPSHOT HANDLER
  void _onSnapshot(QuerySnapshot snapshot) {
    try {
      if (snapshot.docs.isNotEmpty) {
        final products = ProductService.safeMapDocsToProducts(snapshot.docs);

        // replace list (no duplicates)
        state = products;

        _lastDocument = snapshot.docs.last;
        _hasMore = products.length == _limit;
      } else {
        _hasMore = false;
      }
    } catch (e, st) {
      log('AllProductsNotifier listener error: $e');
      log(st.toString());
    }
  }

  /// 🔥 PAGINATION
  Future<void> fetchNextProducts() async {
    if (_isLoading || !_hasMore || _lastDocument == null) return;

    _isLoading = true;

    try {
      final query = FirebaseFirestore.instance
          .collection(ProductService.products)
          .orderBy(FieldPath.documentId, descending: true)
          .startAfterDocument(_lastDocument!)
          .limit(_limit);

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        final products = ProductService.safeMapDocsToProducts(snapshot.docs);
        state = [...state, ...products];
        _lastDocument = snapshot.docs.last;

        if (products.length < _limit) {
          _hasMore = false;
        }
      } else {
        _hasMore = false;
      }
    } catch (e, st) {
      log("AllProductsNotifier fetchNext error: $e");
      log(st.toString());
    }

    _isLoading = false;
  }

  bool get hasMore => _hasMore;
  bool get isLoading => _isLoading;

  @override
  void dispose() {
    _productSubscription?.cancel();
    super.dispose();
  }
}
