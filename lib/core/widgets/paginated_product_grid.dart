import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/all_products_tile.dart';

class PaginatedProductGrid extends StatefulWidget {
  final List<ProductModel> products;
  final int itemsPerPage;
  final ScrollController? scrollController;
  final Widget? header;

  const PaginatedProductGrid({
    super.key,
    required this.products,
    this.itemsPerPage = 50,
    this.scrollController,
    this.header,
  });

  @override
  State<PaginatedProductGrid> createState() => _PaginatedProductGridState();
}

class _PaginatedProductGridState extends State<PaginatedProductGrid> {
  int _currentPage = 1;

  int get _totalPages => (widget.products.length / widget.itemsPerPage).ceil();

  @override
  void didUpdateWidget(PaginatedProductGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.products.length != oldWidget.products.length) {
      if (_currentPage > _totalPages && _totalPages > 0) {
        _currentPage = _totalPages;
      } else if (_totalPages == 0) {
        _currentPage = 1;
      }
    }
  }

  void _goToPage(int page) {
    setState(() {
      _currentPage = page;
    });
    if (widget.scrollController != null && widget.scrollController!.hasClients) {
      widget.scrollController!.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.products.isEmpty) {
      return widget.header ?? const SizedBox.shrink();
    }

    final startIndex = (_currentPage - 1) * widget.itemsPerPage;
    final endIndex = (startIndex + widget.itemsPerPage).clamp(0, widget.products.length);
    final currentProducts = widget.products.sublist(startIndex, endIndex);

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.header != null) widget.header!,
        GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemCount: currentProducts.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 5,
            crossAxisSpacing: 2,
            childAspectRatio: 0.65,
          ),
          itemBuilder: (context, index) {
            return AllProductsTile(product: currentProducts[index]);
          },
        ),
        if (_totalPages > 1)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _currentPage > 1 ? () => _goToPage(_currentPage - 1) : null,
                  color: _currentPage > 1 ? theme.colorScheme.primary : theme.disabledColor,
                ),
                Text(
                  'Page $_currentPage of $_totalPages',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _currentPage < _totalPages ? () => _goToPage(_currentPage + 1) : null,
                  color: _currentPage < _totalPages ? theme.colorScheme.primary : theme.disabledColor,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
