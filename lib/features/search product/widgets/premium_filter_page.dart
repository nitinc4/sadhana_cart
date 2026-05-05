import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/common repo/category/category_notifier.dart';
import 'package:sadhana_cart/core/common model/category/category_model.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common services/product/product_service.dart';
import 'package:sadhana_cart/features/search product/model/product_filter.dart';
import 'package:sadhana_cart/features/search product/view model/filter_product_notifier.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/features/search product/view model/search_and_filter_providers.dart';
import 'package:sadhana_cart/core/common repo/brand/brand_notifier.dart';

/// Flipkart-style filter page with a left sidebar of tabs and
/// a right panel of options. All state is local until APPLY is tapped.
class PremiumFilterPage extends ConsumerStatefulWidget {
  const PremiumFilterPage({super.key});

  @override
  ConsumerState<PremiumFilterPage> createState() => _PremiumFilterPageState();
}

class _PremiumFilterPageState extends ConsumerState<PremiumFilterPage> {
  int _selectedTabIndex = 0;

  double _minPrice = 0;
  double _maxPrice = 250000;
  RangeValues _currentRange = const RangeValues(0, 250000);

  String? _selectedGender;
  String? _selectedBrand;
  String? _selectedSize;
  double? _selectedRating;
  String? _selectedCategory;

  bool _initialized = false;

  // Sorted option lists derived from the product catalog
  List<String> _brands = [];
  List<String> _genders = [];
  List<String> _sizes = [];

  final List<_FilterTab> _tabs = const [
    _FilterTab(label: 'Price', icon: Icons.currency_rupee),
    _FilterTab(label: 'Category', icon: Icons.category_outlined),
    _FilterTab(label: 'Gender', icon: Icons.people_alt_outlined),
    _FilterTab(label: 'Brand', icon: Icons.branding_watermark_outlined),
    _FilterTab(label: 'Size', icon: Icons.straighten_outlined),
    _FilterTab(label: 'Rating', icon: Icons.star_outline_rounded),
  ];

  late TextEditingController _minCtrl;
  late TextEditingController _maxCtrl;

  @override
  void initState() {
    super.initState();
    _minCtrl = TextEditingController();
    _maxCtrl = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initialize());
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  // Global static cache to make filter options instant after first fetch
  static List<String>? _cachedBrands;
  static List<String>? _cachedGenders;
  static List<String>? _cachedSizes;
  static List<ProductModel>? _cachedProducts;

  Future<void> _initialize() async {
    final currentFilter = ref.read(productFilterProvider);
    var products = ref.read(productProvider);

    // Use cache if available for instant opening
    if (_cachedProducts != null && _cachedProducts!.isNotEmpty) {
      products = _cachedProducts!;
    } else if (products.length < 30) {
      try {
        // Reduced to 60 (much faster mapping on UI thread)
        final snap = await FirebaseFirestore.instance
            .collection('products')
            .limit(60)
            .get()
            .timeout(const Duration(seconds: 4));
        products = ProductService.safeMapDocsToProducts(snap.docs);
        _cachedProducts = products;
      } catch (_) {
        // failsafe: don't block user if network fails
      }
    }

    double minP = 0;
    double maxP = 250000;

    if (products.isNotEmpty) {
      final prices = products
          .map((p) => (p.offerprice ?? p.price ?? 0).toDouble())
          .where((v) => v > 0)
          .toList();
      if (prices.isNotEmpty) {
        prices.sort();
        minP = prices.first;
        maxP = prices.last;
        if (maxP <= minP) maxP = minP + 1000;
      }
    }

    // Build option sets with caching
    if (_cachedBrands == null) {
      final rawBrands = ref.read(brandProvider);
      final uniqueBrandsMap = <String, String>{};
      for (final b in rawBrands) {
        if (b.name.trim().isNotEmpty) {
          uniqueBrandsMap.putIfAbsent(b.name.trim().toLowerCase(), () => b.name.trim());
        }
      }
      _brands = uniqueBrandsMap.values.toList()..sort();
      _cachedBrands = _brands;

      final uniqueGendersMap = <String, String>{};
      for (final p in products) {
        if (p.gender != null && p.gender!.trim().isNotEmpty) {
          uniqueGendersMap.putIfAbsent(p.gender!.trim().toLowerCase(), () => p.gender!.trim());
        }
      }
      _genders = uniqueGendersMap.values.toList()..sort();
      _cachedGenders = _genders;

      final sizeSet = <String>{};
      for (final p in products) {
        if (p.sizeoptions != null) sizeSet.addAll(p.sizeoptions!.map((s) => s.toString()));
        if (p.sizevariants != null) sizeSet.addAll(p.sizevariants!.map((v) => v.size));
      }
      _sizes = sizeSet.toList()..sort();
      _cachedSizes = _sizes;
    } else {
      _brands = _cachedBrands ?? [];
      _genders = _cachedGenders ?? [];
      _sizes = _cachedSizes ?? [];
    }

    if (!mounted) return;
    setState(() {
      _minPrice = minP;
      _maxPrice = maxP;
      _currentRange = RangeValues(
        (currentFilter.minPrice?.toDouble() ?? minP).clamp(minP, maxP),
        (currentFilter.maxPrice?.toDouble() ?? maxP).clamp(minP, maxP),
      );
      _minCtrl.text = _currentRange.start.round().toString();
      _maxCtrl.text = _currentRange.end.round().toString();
      _selectedGender = currentFilter.gender;
      _selectedBrand = currentFilter.brand;
      _selectedSize = currentFilter.size;
      _selectedRating = currentFilter.minRating;
      _selectedCategory = currentFilter.category;
      _initialized = true;
    });
  }

  void _resetAll() {
    setState(() {
      _currentRange = RangeValues(_minPrice, _maxPrice);
      _minCtrl.text = _minPrice.round().toString();
      _maxCtrl.text = _maxPrice.round().toString();
      _selectedGender = null;
      _selectedBrand = null;
      _selectedSize = null;
      _selectedRating = null;
      _selectedCategory = null;
    });
  }

  void _applyAndClose() {
    final bool isPriceCustomized =
        _currentRange.start > _minPrice || _currentRange.end < _maxPrice;

    final f = ProductFilter(
      // Store lowercase to match how Firestore data is indexed
      category: _selectedCategory?.trim().toLowerCase(),
      minPrice: isPriceCustomized ? _currentRange.start : null,
      maxPrice: isPriceCustomized ? _currentRange.end : null,
      gender: _selectedGender?.trim(),
      brand: _selectedBrand?.trim(),
      size: _selectedSize?.trim(),
      minRating: _selectedRating,
    );

    ref.read(productFilterProvider.notifier).state = f;
    ref.read(isFilterAppliedProvider.notifier).state = !f.isEmpty;
    // Reset sort to relevance when filters change so results feel consistent
    ref.read(searchSortOrderProvider.notifier).state = SortOrder.relevance;
    Navigator.pop(context);
  }

  int _activeFilterCount() {
    int c = 0;
    if (_currentRange.start > _minPrice || _currentRange.end < _maxPrice) c++;
    if (_selectedCategory != null) c++;
    if (_selectedGender != null) c++;
    if (_selectedBrand != null) c++;
    if (_selectedSize != null) c++;
    if (_selectedRating != null) c++;
    return c;
  }

  bool _hasActiveFilter(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return _currentRange.start > _minPrice || _currentRange.end < _maxPrice;
      case 1:
        return _selectedCategory != null;
      case 2:
        return _selectedGender != null;
      case 3:
        return _selectedBrand != null;
      case 4:
        return _selectedSize != null;
      case 5:
        return _selectedRating != null;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final categoriesAsync = ref.watch(categoryAsyncProvider);
    final activeCount = _activeFilterCount();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          activeCount == 0 ? 'Filters' : 'Filters ($activeCount Applied)',
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        actions: [
          if (activeCount > 0)
            TextButton.icon(
              onPressed: _resetAll,
              icon: const Icon(Icons.refresh_rounded,
                  size: 16, color: AppColor.primaryColor),
              label: const Text(
                'Clear All',
                style: TextStyle(
                  color: AppColor.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFEEEEEE), height: 1),
        ),
      ),
      body: Column(
        children: [
          // ── Main body: LEFT tab bar + RIGHT panel ─────────────────────────
          Expanded(
            child: Row(
              children: [
                // ── Left tab sidebar ──────────────────────────────────────
                Container(
                  width: 108,
                  color: const Color(0xFFF7F7F7),
                  child: ListView.builder(
                    itemCount: _tabs.length,
                    itemBuilder: (_, i) {
                      final isSelected = _selectedTabIndex == i;
                      final hasValue = _hasActiveFilter(i);
                      return GestureDetector(
                        onTap: () => setState(() => _selectedTabIndex = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(
                              vertical: 18, horizontal: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFFF7F7F7),
                            border: Border(
                              left: BorderSide(
                                color: isSelected
                                    ? AppColor.primaryColor
                                    : Colors.transparent,
                                width: 4,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _tabs[i].icon,
                                size: 14, // Slightly smaller for narrow screens
                                color: isSelected
                                    ? AppColor.primaryColor
                                    : Colors.grey[600],
                              ),
                              const SizedBox(width: 5), // Smaller gap
                              Expanded(
                                child: Text(
                                  _tabs[i].label,
                                  maxLines: 1, // Fix for overflow
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12, // More responsive sizing
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppColor.primaryColor
                                        : Colors.grey[700],
                                  ),
                                ),
                              ),
                              if (hasValue)
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFF6B35),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // ── Right content panel ───────────────────────────────────
                Expanded(
                  child: Container(
                    color: Colors.white,
                    child: _buildTabContent(categoriesAsync),
                  ),
                ),
              ],
            ),
          ),

          // ── Bottom apply bar ──────────────────────────────────────────────
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                  top: BorderSide(color: Color(0xFFDDDDDD), width: 1)),
            ),
            child: Row(
              children: [
                // Active-filter summary
                Expanded(
                  child: activeCount == 0
                      ? const Text('No filters applied',
                          style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                              fontSize: 13))
                      : Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: _buildActiveSummaryChips(),
                        ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _applyAndClose,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      activeCount == 0 ? 'APPLY' : 'APPLY ($activeCount)',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildActiveSummaryChips() {
    final chips = <Widget>[];

    void add(String label) {
      chips.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColor.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(label,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColor.primaryColor)),
      ));
    }

    if (_currentRange.start > _minPrice || _currentRange.end < _maxPrice) {
      add('₹${_currentRange.start.toInt()} - ₹${_currentRange.end.toInt()}');
    }
    if (_selectedCategory != null) add(_selectedCategory!);
    if (_selectedGender != null) add(_selectedGender!);
    if (_selectedBrand != null) add(_selectedBrand!);
    if (_selectedSize != null) add('Size: ${_selectedSize!}');
    if (_selectedRating != null)
      add('${_selectedRating!.toInt()}★ & above');
    return chips;
  }

  Widget _buildTabContent(AsyncValue<List<CategoryModel>> categoriesAsync) {
    switch (_selectedTabIndex) {
      case 0:
        return _buildPricePanel();
      case 1:
        return _buildCategoryPanel(categoriesAsync);
      case 2:
        return _buildOptionListPanel(
          items: _genders,
          selected: _selectedGender,
          onChanged: (v) => setState(() => _selectedGender = v),
          emptyMessage: 'No gender options available',
        );
      case 3:
        return _buildOptionListPanel(
          items: _brands,
          selected: _selectedBrand,
          onChanged: (v) => setState(() => _selectedBrand = v),
          emptyMessage: 'No brands available',
          searchable: _brands.length > 8,
        );
      case 4:
        return _buildSizeGrid();
      case 5:
        return _buildRatingPanel();
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Price panel ──────────────────────────────────────────────────────────
  Widget _buildPricePanel() {
    // Preset buckets
    final presets = <_PriceBucket>[
      const _PriceBucket('Under ₹500', 0, 500),
      const _PriceBucket('₹500 – ₹1,000', 500, 1000),
      const _PriceBucket('₹1,000 – ₹2,500', 1000, 2500),
      const _PriceBucket('₹2,500 – ₹5,000', 2500, 5000),
      const _PriceBucket('₹5,000 – ₹10,000', 5000, 10000),
      const _PriceBucket('Above ₹10,000', 10000, double.infinity),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      children: [
        const Text('Price Range',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 20),

        // Range display
        Row(
          children: [
            _priceInputBox('Min', _minCtrl, (val) {
              double? parsed = double.tryParse(val);
              if (parsed != null) {
                setState(() {
                  double v = parsed;
                  if (v < _minPrice) _minPrice = v;
                  if (v > _currentRange.end) v = _currentRange.end;
                  _currentRange = RangeValues(v, _currentRange.end);
                  _minCtrl.text = v.round().toString();
                });
              } else {
                _minCtrl.text = _currentRange.start.round().toString();
              }
            }),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('–', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            _priceInputBox('Max', _maxCtrl, (val) {
              double? parsed = double.tryParse(val);
              if (parsed != null) {
                setState(() {
                  double v = parsed;
                  if (v > _maxPrice) _maxPrice = v;
                  if (v < _currentRange.start) v = _currentRange.start;
                  _currentRange = RangeValues(_currentRange.start, v);
                  _maxCtrl.text = v.round().toString();
                });
              } else {
                _maxCtrl.text = _currentRange.end.round().toString();
              }
            }),
          ],
        ),
        const SizedBox(height: 16),

        // Slider
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            rangeThumbShape:
                const RoundRangeSliderThumbShape(enabledThumbRadius: 10),
            overlayShape:
                const RoundSliderOverlayShape(overlayRadius: 20),
          ),
          child: RangeSlider(
            values: _currentRange,
            min: _minPrice,
            max: _maxPrice,
            activeColor: AppColor.primaryColor,
            inactiveColor: const Color(0xFFDDDDDD),
            onChanged: (v) => setState(() {
              _currentRange = v;
              _minCtrl.text = v.start.round().toString();
              _maxCtrl.text = v.end.round().toString();
            }),
          ),
        ),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('₹${_minPrice.toInt()}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            Text('₹${_maxPrice.toInt()}',
                style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          ],
        ),
        const SizedBox(height: 24),

        const Text('Quick Select',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF666666))),
        const SizedBox(height: 12),

        // Price preset chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: presets.map((b) {
            final effectiveMax =
                b.max == double.infinity ? _maxPrice : b.max;
            final isActive = _currentRange.start == b.min.clamp(_minPrice, _maxPrice) &&
                _currentRange.end == effectiveMax.clamp(_minPrice, _maxPrice);
            return GestureDetector(
              onTap: () {
                setState(() {
                  _currentRange = RangeValues(
                    b.min.clamp(_minPrice, _maxPrice),
                    effectiveMax.clamp(_minPrice, _maxPrice),
                  );
                  _minCtrl.text = _currentRange.start.round().toString();
                  _maxCtrl.text = _currentRange.end.round().toString();
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColor.primaryColor
                      : AppColor.primaryColor.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isActive
                        ? AppColor.primaryColor
                        : AppColor.primaryColor.withOpacity(0.25),
                  ),
                ),
                child: Text(
                  b.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.white : AppColor.primaryColor,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _priceInputBox(String label, TextEditingController ctrl, Function(String) onSubmitted) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        decoration: BoxDecoration(
          border: Border.all(color: AppColor.primaryColor.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                prefixText: '₹',
                prefixStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF222222)),
              ),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF222222)),
              onSubmitted: onSubmitted,
            ),
          ],
        ),
      ),
    );
  }

  // ── Category panel ───────────────────────────────────────────────────────
  Widget _buildCategoryPanel(AsyncValue<List<CategoryModel>> categoriesAsync) {
    return categoriesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          Center(child: Text('Error loading categories: $e')),
      data: (categories) => _buildOptionListPanel(
        items: categories.map((c) => c.name).toList(),
        selected: _selectedCategory,
        onChanged: (v) => setState(() => _selectedCategory = v),
        emptyMessage: 'No categories available',
      ),
    );
  }

  // ── Generic option list (checkbox style, single-select) ──────────────────
  Widget _buildOptionListPanel({
    required List<String> items,
    required String? selected,
    required ValueChanged<String?> onChanged,
    required String emptyMessage,
    bool searchable = false,
  }) {
    if (items.isEmpty) {
      return Center(
        child: Text(emptyMessage,
            style: const TextStyle(color: Colors.grey, fontSize: 13)),
      );
    }

    return _OptionList(
      items: items,
      selected: selected,
      onChanged: onChanged,
      searchable: searchable,
    );
  }

  // ── Size chip grid ───────────────────────────────────────────────────────
  Widget _buildSizeGrid() {
    if (_sizes.isEmpty) {
      return const Center(
        child: Text('No sizes available',
            style: TextStyle(color: Colors.grey, fontSize: 13)),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Select Size',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _sizes.map((s) {
            final isSelected = _selectedSize == s;
            return GestureDetector(
              onTap: () =>
                  setState(() => _selectedSize = isSelected ? null : s),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 54,
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? AppColor.primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? AppColor.primaryColor
                        : const Color(0xFFCCCCCC),
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                              color: AppColor.primaryColor.withOpacity(0.25),
                              blurRadius: 6,
                              offset: const Offset(0, 2))
                        ]
                      : null,
                ),
                child: Text(
                  s,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: isSelected ? Colors.white : const Color(0xFF444444),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Rating panel ─────────────────────────────────────────────────────────
  Widget _buildRatingPanel() {
    final ratings = [4.0, 3.0, 2.0, 1.0];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      children: [
        const Text('Minimum Rating',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 16),
        ...ratings.map((r) {
          final isSelected = _selectedRating == r;
          return GestureDetector(
            onTap: () =>
                setState(() => _selectedRating = isSelected ? null : r),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColor.primaryColor.withOpacity(0.07)
                    : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? AppColor.primaryColor
                      : const Color(0xFFDDDDDD),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  // Stars (Slightly smaller to fit narrow screens)
                  ...List.generate(5, (i) {
                    return Icon(
                      i < r.toInt()
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 16,
                      color: i < r.toInt()
                          ? const Color(0xFFFFC107)
                          : const Color(0xFFCCCCCC),
                    );
                  }),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${r.toInt()} Stars & above',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: isSelected
                            ? AppColor.primaryColor
                            : const Color(0xFF444444),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  AnimatedOpacity(
                    opacity: isSelected ? 1 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: const Icon(Icons.check_circle_rounded,
                        color: AppColor.primaryColor, size: 18),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Option list with optional search bar
// ─────────────────────────────────────────────

class _OptionList extends StatefulWidget {
  final List<String> items;
  final String? selected;
  final ValueChanged<String?> onChanged;
  final bool searchable;

  const _OptionList({
    required this.items,
    required this.selected,
    required this.onChanged,
    this.searchable = false,
  });

  @override
  State<_OptionList> createState() => _OptionListState();
}

class _OptionListState extends State<_OptionList> {
  String _search = '';
  final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items
        .where((i) => i.toLowerCase().contains(_search.toLowerCase()))
        .toList();

    return Column(
      children: [
        if (widget.searchable)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _ctrl,
              onChanged: (v) => setState(() => _search = v),
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search...',
                hintStyle:
                    const TextStyle(color: Colors.grey, fontSize: 14),
                prefixIcon:
                    const Icon(Icons.search, size: 20, color: Colors.grey),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: Color(0xFFDDDDDD)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: Color(0xFFDDDDDD)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColor.primaryColor),
                ),
              ),
            ),
          ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text('No matches',
                      style: TextStyle(color: Colors.grey, fontSize: 13)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(
                      height: 1, indent: 52, color: Color(0xFFF0F0F0)),
                  itemBuilder: (_, i) {
                    final item = filtered[i];
                    // Case-insensitive match so filters stored as lowercase still
                    // highlight the correct option in the UI
                    final isSelected = widget.selected != null &&
                        widget.selected!.toLowerCase() == item.toLowerCase();
                    return InkWell(
                      onTap: () =>
                          widget.onChanged(isSelected ? null : item),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColor.primaryColor
                                    : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColor.primaryColor
                                      : const Color(0xFFCCCCCC),
                                  width: isSelected ? 0 : 1.5,
                                ),
                              ),
                              child: isSelected
                                  ? const Icon(Icons.check,
                                      size: 14, color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                item,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 14,
                                  color: isSelected
                                      ? AppColor.primaryColor
                                      : const Color(0xFF333333),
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
      ],
    );
  }
}

// ─────────────────────────────────────────────
// Helper data classes
// ─────────────────────────────────────────────

class _FilterTab {
  final String label;
  final IconData icon;
  const _FilterTab({required this.label, required this.icon});
}

class _PriceBucket {
  final String label;
  final double min;
  final double max;
  const _PriceBucket(this.label, this.min, this.max);
}
