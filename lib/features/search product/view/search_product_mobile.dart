import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/features/home screen/widgets/all_products_tile.dart';
import 'package:sadhana_cart/core/widgets/paginated_product_grid.dart';
import 'package:sadhana_cart/core/skeletonizer/product_grid_loader.dart';
import 'package:sadhana_cart/features/search product/model/product_filter.dart';
import 'package:sadhana_cart/features/search product/view model/filter_product_notifier.dart';
import 'package:sadhana_cart/features/search product/view model/search_and_filter_providers.dart';
import 'package:sadhana_cart/features/search product/widgets/premium_filter_page.dart';
import 'package:sadhana_cart/features/search product/widgets/voice_search_button.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/features/home%20screen/model/custom_home_page_drawer.dart';


class SearchProductMobile extends ConsumerStatefulWidget {
  const SearchProductMobile({super.key});

  @override
  ConsumerState<SearchProductMobile> createState() =>
      _SearchProductMobileState();
}

class _SearchProductMobileState extends ConsumerState<SearchProductMobile>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  /// True while the text field is focused → shows live suggestions.
  bool _isTyping = false;

  /// Debounce timer for live suggestions.
  Timer? _debounceTimer;

  /// The raw text currently in the field (updated on every keystroke).
  String _liveQuery = '';

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentQuery = ref.read(searchQueryProvider);
      if (currentQuery.isNotEmpty) {
        _searchController.text = currentQuery;
        _liveQuery = currentQuery;
      }
    });
  }

  void _onFocusChange() {
    setState(() {
      _isTyping = _focusNode.hasFocus;
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ── Called on every keystroke ──────────────────────────────────────────────
  void _onTextChanged(String val) {
    setState(() => _liveQuery = val);
    _debounceTimer?.cancel();
    // After 350 ms of silence, commit the query so results refresh live.
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      _commitQuery(val, addToHistory: false);
    });
  }

  // ── Called when user presses Search key or taps a suggestion ──────────────
  void _submitSearch(String query) {
    _debounceTimer?.cancel();
    _focusNode.unfocus();
    // Sync controller text with the selected/submitted query
    if (_searchController.text != query) {
      _searchController.text = query;
      _searchController.selection = TextSelection.fromPosition(
        TextPosition(offset: query.length),
      );
    }
    setState(() => _liveQuery = query);
    _commitQuery(query, addToHistory: true);
  }

  void _commitQuery(String query, {required bool addToHistory}) {
    final q = query.trim().toLowerCase();
    ref.read(searchQueryProvider.notifier).state = q;

    if (addToHistory && q.isNotEmpty) {
      final history = ref.read(userSearchHistoryProvider);
      if (!history.contains(query.trim())) {
        ref.read(userSearchHistoryProvider.notifier).state =
            [query.trim(), ...history].take(10).toList();
      }
    }
  }

  void _clearSearch() {
    _debounceTimer?.cancel();
    _searchController.clear();
    setState(() => _liveQuery = '');
    ref.read(searchQueryProvider.notifier).state = '';
  }

  void _clearAllFilters() {
    ref.read(productFilterProvider.notifier).state = ProductFilter.empty;
    ref.read(isFilterAppliedProvider.notifier).state = false;
  }

  // ── Handle back / dismiss ──────────────────────────────────────────────────
  void _handleBack() {
    if (_isTyping) {
      _focusNode.unfocus();
    } else {
      final query = ref.read(searchQueryProvider);
      final isFilter = ref.read(isFilterAppliedProvider);
      if (query.isNotEmpty || isFilter) {
        _clearSearch();
        _clearAllFilters();
      } else {
        if (Navigator.canPop(context)) Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = ref.watch(searchQueryProvider);
    final isFilterApplied = ref.watch(isFilterAppliedProvider);
    final resultsAsync = ref.watch(searchAndFilterResultsProvider);
    final sortOrder = ref.watch(searchSortOrderProvider);
    final filter = ref.watch(productFilterProvider);

    final showResults = query.isNotEmpty || isFilterApplied;
    final activeFilterCount = _countActiveFilters(filter, isFilterApplied);

    return Scaffold(
      drawer: const CustomHomePageDrawer(),
      backgroundColor: theme.brightness == Brightness.dark 
          ? theme.scaffoldBackgroundColor 
          : const Color(0xFFF4F6FB),
      body: Column(
        children: [
          // ── App bar + search bar ──────────────────────────────────────────
          _SearchHeader(
            controller: _searchController,
            focusNode: _focusNode,
            liveQuery: _liveQuery,
            activeFilterCount: activeFilterCount,
            showResults: showResults,
            onChanged: _onTextChanged,
            onSubmitted: _submitSearch,
            onClear: _clearSearch,
            onBack: _handleBack,
            onVoiceResult: () => _submitSearch(_searchController.text),
            onFilterTap: () {
              _focusNode.unfocus();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PremiumFilterPage()),
              );
            },
          ),

          // ── Sort + active-filter chip bar (only when showing results) ─────
          if (showResults && !_isTyping)
            _SortAndFilterBar(
              sortOrder: sortOrder,
              filter: filter,
              isFilterApplied: isFilterApplied,
              onSortChanged: (s) =>
                  ref.read(searchSortOrderProvider.notifier).state = s,
              onClearFilter: _clearAllFilters,
              onRemoveCategory: () => _patchFilter(ref, category: null),
              onRemoveGender: () => _patchFilter(ref, gender: null),
              onRemoveBrand: () => _patchFilter(ref, brand: null),
              onRemoveSize: () => _patchFilter(ref, size: null),
              onRemoveRating: () => _patchFilter(ref, minRating: null),
              onRemovePrice: () =>
                  _patchFilter(ref, minPrice: null, maxPrice: null),
            ),

          // ── Main content area ─────────────────────────────────────────────
          Expanded(
            child: _isTyping
                ? _SuggestionsPanel(
                    query: _liveQuery,
                    onSelectSuggestion: _submitSearch,
                    onSelectProduct: _openProduct,
                  )
                : !showResults
                    ? _LandingPage(
                        onSearchTap: (text) {
                          _searchController.text = text;
                          _submitSearch(text);
                        },
                      )
                    : _ResultsGrid(
                        resultsAsync: resultsAsync,
                        query: query,
                        onClearSearch: _clearSearch,
                      ),
          ),
        ],
      ),
    );
  }

  /// Returns number of individually active filter slots.
  int _countActiveFilters(ProductFilter f, bool isApplied) {
    if (!isApplied) return 0;
    int c = 0;
    if (f.category != null) c++;
    if (f.gender != null) c++;
    if (f.brand != null) c++;
    if (f.size != null) c++;
    if (f.minRating != null) c++;
    if (f.minPrice != null || f.maxPrice != null) c++;
    return c;
  }

  void _patchFilter(
    WidgetRef ref, {
    Object? category = const _Keep(),
    Object? gender = const _Keep(),
    Object? brand = const _Keep(),
    Object? size = const _Keep(),
    Object? minRating = const _Keep(),
    Object? minPrice = const _Keep(),
    Object? maxPrice = const _Keep(),
  }) {
    final current = ref.read(productFilterProvider);
    final updated = ProductFilter(
      category: category is _Keep ? current.category : (category as String?),
      gender: gender is _Keep ? current.gender : (gender as String?),
      brand: brand is _Keep ? current.brand : (brand as String?),
      size: size is _Keep ? current.size : (size as String?),
      minRating:
          minRating is _Keep ? current.minRating : (minRating as double?),
      minPrice: minPrice is _Keep ? current.minPrice : (minPrice as num?),
      maxPrice: maxPrice is _Keep ? current.maxPrice : (maxPrice as num?),
    );
    ref.read(productFilterProvider.notifier).state = updated;
    ref.read(isFilterAppliedProvider.notifier).state = !updated.isEmpty;
  }

  void _openProduct(ProductModel product) {
    navigateToProductDesignBasedOnCategory(
      context: context,
      categoryName: product.category ?? '',
      product: product,
    );
  }
}

class _Keep {
  const _Keep();
}

// ═══════════════════════════════════════════════════════════════════════════
// SEARCH HEADER WIDGET
// ═══════════════════════════════════════════════════════════════════════════

class _SearchHeader extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String liveQuery;
  final int activeFilterCount;
  final bool showResults;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onBack;
  final VoidCallback onVoiceResult;
  final VoidCallback onFilterTap;

  const _SearchHeader({
    required this.controller,
    required this.focusNode,
    required this.liveQuery,
    required this.activeFilterCount,
    required this.showResults,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onBack,
    required this.onVoiceResult,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColor.primaryColor, Color(0xFF1E88E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 12),
          child: Row(
            children: [
              // Back button
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
                onPressed: onBack,
              ),

              // Search text field
              Expanded(
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                          color: theme.brightness == Brightness.dark 
                              ? Colors.black26 
                              : const Color(0x22000000),
                          blurRadius: 4,
                          offset: const Offset(0, 2)),
                    ],
                  ),
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    textInputAction: TextInputAction.search,
                    style: TextStyle(
                        fontSize: 15, 
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.onSurface),
                    decoration: InputDecoration(
                      hintText: 'Search products, brands & more',
                      hintStyle: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 14,
                          fontWeight: FontWeight.normal),
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 12, right: 6),
                        child: Icon(Icons.search,
                            color: theme.brightness == Brightness.dark 
                                ? theme.colorScheme.primary.withOpacity(0.8) 
                                : AppColor.primaryColor, 
                            size: 22),
                      ),
                      prefixIconConstraints:
                          const BoxConstraints(minWidth: 40, minHeight: 40),
                      suffixIcon: liveQuery.isNotEmpty
                          ? GestureDetector(
                              onTap: onClear,
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Icon(Icons.cancel,
                                    color: Colors.grey[400], size: 20),
                              ),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ),
              
              // Voice search button (Next to the search bar)
              const SizedBox(width: 8),
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: theme.brightness == Brightness.dark 
                          ? Colors.black26 
                          : const Color(0x22000000),
                      blurRadius: 4,
                      offset: const Offset(0, 2)),
                  ],
                ),
                child: VoiceSearchButton(
                  controller: controller,
                  onResult: onVoiceResult,
                ),
              ),

              // Filter button (always visible)
              const SizedBox(width: 8),
              InkWell(
                onTap: onFilterTap,
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.brightness == Brightness.dark 
                            ? theme.colorScheme.surface.withOpacity(0.12)
                            : Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.6), width: 1.2),
                      ),
                      child: const Icon(Icons.tune,
                          color: Colors.white, size: 22),
                    ),
                    if (activeFilterCount > 0)
                      Positioned(
                        top: -5,
                        right: -5,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF6B35),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '$activeFilterCount',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// SORT + ACTIVE FILTER CHIP BAR
// ═══════════════════════════════════════════════════════════════════════════

class _SortAndFilterBar extends ConsumerWidget {
  final SortOrder sortOrder;
  final ProductFilter filter;
  final bool isFilterApplied;
  final ValueChanged<SortOrder> onSortChanged;
  final VoidCallback onClearFilter;
  final VoidCallback onRemoveCategory;
  final VoidCallback onRemoveGender;
  final VoidCallback onRemoveBrand;
  final VoidCallback onRemoveSize;
  final VoidCallback onRemoveRating;
  final VoidCallback onRemovePrice;

  const _SortAndFilterBar({
    required this.sortOrder,
    required this.filter,
    required this.isFilterApplied,
    required this.onSortChanged,
    required this.onClearFilter,
    required this.onRemoveCategory,
    required this.onRemoveGender,
    required this.onRemoveBrand,
    required this.onRemoveSize,
    required this.onRemoveRating,
    required this.onRemovePrice,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final resultsAsync = ref.watch(searchAndFilterResultsProvider);
    final resultCount = resultsAsync.maybeWhen(
        data: (list) => list.length, orElse: () => null);

    final List<Widget> chips = [];

    // Sort chip (always first)
    chips.add(
      _buildSortDropdownChip(context),
    );

    // ── Active filter chips ──
    if (isFilterApplied) {
      if (filter.minPrice != null || filter.maxPrice != null) {
        final minStr =
            filter.minPrice != null ? '₹${filter.minPrice!.toInt()}' : '₹0';
        final maxStr =
            filter.maxPrice != null ? '₹${filter.maxPrice!.toInt()}' : '∞';
        chips.add(_filterChip(theme, '$minStr - $maxStr', onRemovePrice));
      }
      if (filter.category != null) {
        chips.add(_filterChip(theme, _toTitleCase(filter.category!), onRemoveCategory));
      }
      if (filter.gender != null) {
        chips.add(_filterChip(theme, _toTitleCase(filter.gender!), onRemoveGender));
      }
      if (filter.brand != null) {
        chips.add(_filterChip(theme, filter.brand!, onRemoveBrand));
      }
      if (filter.size != null) {
        chips.add(_filterChip(theme, 'Size: ${filter.size!}', onRemoveSize));
      }
      if (filter.minRating != null) {
        chips.add(_filterChip(
            theme, '${filter.minRating!.toInt()}★ & above', onRemoveRating));
      }
    }

    return Container(
      color: theme.scaffoldBackgroundColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Result count row
          if (resultCount != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  Text(
                    '$resultCount Result${resultCount == 1 ? '' : 's'}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const Spacer(),
                  if (isFilterApplied)
                    GestureDetector(
                      onTap: onClearFilter,
                      child: Text(
                        'Clear All Filters',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // Scrollable chip row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(children: chips),
          ),

          Divider(height: 1, color: theme.dividerColor),
        ],
      ),
    );
  }

  Widget _buildSortDropdownChip(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: PopupMenuButton<SortOrder>(
        onSelected: onSortChanged,
        offset: const Offset(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: sortOrder != SortOrder.relevance
                ? theme.colorScheme.primary
                : theme.colorScheme.surface,
            border: Border.all(
              color: sortOrder != SortOrder.relevance
                  ? theme.colorScheme.primary
                  : theme.dividerColor,
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sort,
                  size: 16,
                  color: sortOrder != SortOrder.relevance
                      ? Colors.white
                      : const Color(0xFF555555)),
              const SizedBox(width: 6),
              Text(
                sortOrder.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: sortOrder != SortOrder.relevance
                      ? Colors.white
                      : const Color(0xFF333333),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.keyboard_arrow_down,
                  size: 16,
                  color: sortOrder != SortOrder.relevance
                      ? Colors.white
                      : const Color(0xFF555555)),
            ],
          ),
        ),
        itemBuilder: (_) => SortOrder.values.map((s) {
          return PopupMenuItem<SortOrder>(
            value: s,
            child: Row(
              children: [
                Icon(
                  _sortIcon(s),
                  size: 18,
                  color: sortOrder == s
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface.withOpacity(0.6),
                ),
                const SizedBox(width: 10),
                Text(
                  s.label,
                  style: TextStyle(
                    fontWeight: sortOrder == s
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: sortOrder == s
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                  ),
                ),
                if (sortOrder == s) ...[
                  const Spacer(),
                  const Icon(Icons.check,
                      size: 16, color: AppColor.primaryColor),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _sortIcon(SortOrder s) {
    switch (s) {
      case SortOrder.relevance:
        return Icons.auto_awesome;
      case SortOrder.priceLowHigh:
        return Icons.arrow_upward;
      case SortOrder.priceHighLow:
        return Icons.arrow_downward;
      case SortOrder.topRated:
        return Icons.star_rounded;
      case SortOrder.newest:
        return Icons.new_releases_outlined;
    }
  }

  Widget _filterChip(ThemeData theme, String label, VoidCallback onRemove) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withOpacity(0.08),
          border: Border.all(color: theme.colorScheme.primary.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onRemove,
              child: Icon(Icons.close,
                  size: 15, color: theme.colorScheme.primary),
            ),
          ],
        ),
      ),
    );
  }

  String _toTitleCase(String s) {
    if (s.isEmpty) return s;
    return s.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }
}

class _SuggestionsPanel extends ConsumerWidget {
  final String query;
  final ValueChanged<String> onSelectSuggestion;
  final ValueChanged<ProductModel> onSelectProduct;

  const _SuggestionsPanel({
    required this.query,
    required this.onSelectSuggestion,
    required this.onSelectProduct,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trimmed = query.trim();
    // Show live product suggestions even for a single letter
    if (trimmed.isEmpty) {
      return _EmptyQueryHints(onTap: onSelectSuggestion);
    }

    final suggestionsAsync =
        ref.watch(searchSuggestionsProvider(query.trim().toLowerCase()));

    return suggestionsAsync.when(
      data: (suggestions) {
        if (suggestions.isEmpty) {
          return _NoSuggestionHint(query: query, onTap: onSelectSuggestion);
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: suggestions.length,
          separatorBuilder: (context, _) =>
              Divider(height: 1, indent: 68, color: Theme.of(context).dividerColor),
          itemBuilder: (context, index) {
            final p = suggestions[index];
            return _SuggestionTile(
              product: p,
              query: query,
              onTap: () => onSelectProduct(p),
              onFillTap: () => onSelectSuggestion(p.name ?? ''),
            );
          },
        );
      },
      loading: () => ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: 5,
        itemBuilder: (_, __) => _SuggestionSkeleton(),
      ),
      error: (_, __) =>
          _NoSuggestionHint(query: query, onTap: onSelectSuggestion),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  final ProductModel product;
  final String query;
  final VoidCallback onTap;
  final VoidCallback onFillTap;

  const _SuggestionTile({
    required this.product,
    required this.query,
    required this.onTap,
    required this.onFillTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: product.images?.isNotEmpty == true
                  ? Image.network(
                      product.images![0],
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (context, __, ___) => _imageFallback(context),
                    )
                  : _imageFallback(context),
            ),
            const SizedBox(width: 14),

            // Name + category
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _HighlightedText(
                    text: product.name ?? '',
                    query: query,
                    style: TextStyle(
                        fontWeight: FontWeight.w600, 
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurface),
                  ),
                  if (product.category != null) ...[
                    const SizedBox(height: 2),
                      Text(
                        'in ${product.category}',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), 
                            fontSize: 12),
                      ),
                  ],
                ],
              ),
            ),

            // Price
            if (product.offerprice != null)
              Text(
                '₹${product.offerprice}',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.primary),
              ),

            const SizedBox(width: 8),
            IconButton(
              icon: Icon(Icons.north_west, size: 18, color: Colors.grey[400]),
              onPressed: onFillTap,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imageFallback(BuildContext context) => Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(6)),
        child: Icon(Icons.image_not_supported,
            color: Theme.of(context).colorScheme.onSurfaceVariant, size: 20),
      );
}

/// Highlights the portion of [text] that matches [query].
class _HighlightedText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle style;

  const _HighlightedText(
      {required this.text, required this.query, required this.style});

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final idx = lower.indexOf(q);
    if (idx == -1) {
      return Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis);
    }
    return Text.rich(
      TextSpan(children: [
        if (idx > 0) TextSpan(text: text.substring(0, idx), style: style),
        TextSpan(
          text: text.substring(idx, idx + q.length),
          style: style.copyWith(
              color: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.08)),
        ),
        if (idx + q.length < text.length)
          TextSpan(text: text.substring(idx + q.length), style: style),
      ]),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _SuggestionSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(6))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                    height: 12,
                    width: 180,
                    decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.white10 
                            : Colors.grey[200],
                        borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 6),
                Container(
                    height: 10,
                    width: 100,
                    decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(4))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyQueryHints extends ConsumerWidget {
  final ValueChanged<String> onTap;
  const _EmptyQueryHints({required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final history = ref.watch(userSearchHistoryProvider);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      children: [
        if (history.isNotEmpty) ...[
          _sectionHeader(theme, 'Recent', onClear: () {
            ref.read(userSearchHistoryProvider.notifier).state = [];
          }),
          const SizedBox(height: 10),
          ...history.map((h) => _historyTile(theme, h, onTap)),
          const SizedBox(height: 24),
        ],
        _sectionHeader(theme, 'Popular Searches'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            'T-Shirts', 'Shoes', 'Jackets', 'Kurti',
            'Pants', 'Personal Care'
          ].map((t) => _trendingChip(theme, t, onTap)).toList(),
        ),
      ],
    );
  }

  Widget _sectionHeader(ThemeData theme, String title, {VoidCallback? onClear}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700, 
                fontSize: 14, 
                color: theme.colorScheme.onSurface)),
        if (onClear != null)
          GestureDetector(
            onTap: onClear,
            child: const Text('Clear',
                style: TextStyle(
                    color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500)),
          ),
      ],
    );
  }

  Widget _historyTile(ThemeData theme, String text, ValueChanged<String> onTap) {
    return InkWell(
      onTap: () => onTap(text),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(Icons.history, size: 20, color: theme.colorScheme.onSurface.withOpacity(0.5)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(text,
                  style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface.withOpacity(0.8))),
            ),
            Icon(Icons.north_west, size: 16, color: theme.colorScheme.onSurface.withOpacity(0.3)),
          ],
        ),
      ),
    );
  }

  Widget _trendingChip(ThemeData theme, String text, ValueChanged<String> onTap) {
    return GestureDetector(
      onTap: () => onTap(text),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border.all(color: theme.dividerColor),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.trending_up, size: 15, color: Colors.grey),
            const SizedBox(width: 6),
            Text(text,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface.withOpacity(0.8))),
          ],
        ),
      ),
    );
  }
}

class _NoSuggestionHint extends StatelessWidget {
  final String query;
  final ValueChanged<String> onTap;
  const _NoSuggestionHint({required this.query, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(query),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(
          children: [
            Icon(Icons.search, color: Theme.of(context).colorScheme.primary, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Search for  ',
                  style:
                      TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
                  children: [
                    TextSpan(
                      text: '"$query"',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary),
                    ),
                  ],
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// LANDING PAGE  (no query, no filter)
// ═══════════════════════════════════════════════════════════════════════════

class _LandingPage extends ConsumerWidget {
  final ValueChanged<String> onSearchTap;
  const _LandingPage({required this.onSearchTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final history = ref.watch(userSearchHistoryProvider);

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      children: [
        if (history.isNotEmpty) ...[
          _header(theme, 'Recent Searches', action: 'Clear', onAction: () {
            ref.read(userSearchHistoryProvider.notifier).state = [];
          }),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: history
                .map((h) => _historyChip(theme, h, () => onSearchTap(h)))
                .toList(),
          ),
          const SizedBox(height: 28),
        ],
        _header(theme, 'Trending Now'),
        const SizedBox(height: 12),
        GridView.extent(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          maxCrossAxisExtent: 160,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.8,
          children: const [
            _TrendTile('T-Shirts', Icons.local_fire_department),
            _TrendTile('Shoes', Icons.directions_run),
            _TrendTile('Jackets', Icons.ac_unit),
            _TrendTile('Kurti', Icons.dry_cleaning),
            _TrendTile('Pants', Icons.style),
            _TrendTile('Personal Care', Icons.person),
          ].map((t) => GestureDetector(
                onTap: () => onSearchTap(t.label),
                child: t,
              )).toList(),
        ),
      ],
    );
  }

  Widget _header(ThemeData theme, String text, {String? action, VoidCallback? onAction}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(text,
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: theme.colorScheme.onSurface)),
        if (action != null && onAction != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action,
                style: const TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ),
      ],
    );
  }

  Widget _historyChip(ThemeData theme, String text, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border.all(color: theme.dividerColor),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: theme.brightness == Brightness.dark 
                    ? Colors.black26 
                    : Colors.black.withOpacity(0.04),
                blurRadius: 4,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.history, size: 15, color: Colors.grey),
            const SizedBox(width: 6),
            Text(text,
                style: TextStyle(
                    fontSize: 13, 
                    fontWeight: FontWeight.w500, 
                    color: theme.colorScheme.onSurface.withOpacity(0.8))),
          ],
        ),
      ),
    );
  }
}

class _TrendTile extends StatelessWidget {
  final String label;
  final IconData icon;
  const _TrendTile(this.label, this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColor.primaryColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColor.primaryColor.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColor.primaryColor),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// RESULTS GRID
// ═══════════════════════════════════════════════════════════════════════════

class _ResultsGrid extends StatelessWidget {
  final AsyncValue<List<ProductModel>> resultsAsync;
  final String query;
  final VoidCallback onClearSearch;

  const _ResultsGrid({
    required this.resultsAsync,
    required this.query,
    required this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    return resultsAsync.when(
      data: (results) {
        if (results.isEmpty) {
          return _emptyState(context);
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: PaginatedProductGrid(
            products: results,
            itemsPerPage: 50,
          ),
        );
      },
      loading: () => GridView.builder(
        padding: const EdgeInsets.all(10),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.65,
        ),
        itemCount: 8,
        itemBuilder: (_, __) => const ProductGridLoader(),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off_rounded,
                  size: 56, color: Color(0xFFBBBBBB)),
              const SizedBox(height: 16),
              const Text('Something went wrong',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 8),
              Text('$e',
                  style:
                      const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: AppColor.primaryColor.withOpacity(0.07),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off_rounded,
                  size: 54,
                  color: AppColor.primaryColor.withOpacity(0.5)),
            ),
            const SizedBox(height: 24),
            Text(
              query.isEmpty ? 'No Products Found' : 'No results for "$query"',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Try checking your spelling,\nusing different keywords, or removing filters.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13, 
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6), 
                  height: 1.5),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: onClearSearch,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                elevation: 0,
                minimumSize: const Size(180, 48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
              ),
              child: const Text('Clear Search',
                  style:
                      TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
