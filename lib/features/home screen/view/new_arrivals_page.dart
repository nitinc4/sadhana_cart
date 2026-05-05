import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/skeletonizer/product_grid_loader.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common services/product/product_service.dart';
import 'package:sadhana_cart/features/home screen/widgets/all_products_tile.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class NewArrivalsPage extends ConsumerStatefulWidget {
  const NewArrivalsPage({super.key});

  @override
  ConsumerState<NewArrivalsPage> createState() => _NewArrivalsPageState();
}

class _NewArrivalsPageState extends ConsumerState<NewArrivalsPage> {
  bool _loading = true;
  List<ProductModel> _products = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    // Defer loading to after first frame to avoid modifying providers during build/initState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNewArrivals();
    });
  }

  Future<void> _loadNewArrivals() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final limit = 20;
      final result = await ProductService.fetchProductByPagination(
        ref: ref, // ✅ WidgetRef from ConsumerState
        limit: limit,
      );

      log('NewArrivals: paginated fetch returned ${result.products.length} products');

      if (!mounted) return;

      List<ProductModel> products = result.products;

      // If paginated result has fewer than requested limit, and we need more diversity,
      // fetch a safe sample and merge.
      if (products.length < limit && products.length < 5) {
        log('NewArrivals: result set small (${products.length}), fetching safe sample');
        final all = await ProductService.fetchProducts();
        if (!mounted) return;

        // combine and dedupe by productid (using a Set for performance)
        final Map<String, ProductModel> map = {};
        for (final p in products) {
          if ((p.productid ?? '').trim().isNotEmpty) {
            map[p.productid!] = p;
          }
        }
        for (final p in all) {
          if ((p.productid ?? '').trim().isNotEmpty) {
            map[p.productid!] = p;
          }
        }

        products = map.values.toList();

        // sort by productid desc (assumes productid increments or lexicographically sortable)
        products.sort((a, b) => (b.productid ?? '').compareTo(a.productid ?? ''));

        // take up to limit
        if (products.length > limit) products = products.take(limit).toList();
      }

      if (products.isNotEmpty) {
        setState(() {
          _products = products;
        });
      } else {
        log('NewArrivals: no products found after merge');
        setState(() {
          _products = [];
        });
      }
    } catch (e, st) {
      log('NewArrivals: error loading products: $e\n$st');
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.newArrivals),
      ),
      body: _loading
          ? GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.65,
        ),
        itemCount: 8,
        itemBuilder: (context, index) => const ProductGridLoader(),
      )
          : _error != null
          ? Center(child: Text(_error!))
          : _products.isEmpty
          ? Center(child: Text(l10n.noProductsFound))
          : RefreshIndicator(
        onRefresh: _loadNewArrivals,
        child: GridView.builder(
          padding: const EdgeInsets.all(12),
          physics:
          const AlwaysScrollableScrollPhysics(), // helps pull-to-refresh even with few items [web:31]
          gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.65,
          ),
          itemCount: _products.length,
          itemBuilder: (context, index) {
            final product = _products[index];
            return AllProductsTile(product: product);
          },
        ),
      ),
    );
  }
}
