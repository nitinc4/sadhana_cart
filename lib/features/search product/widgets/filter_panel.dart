import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common repo/category/category_notifier.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/widgets/custom_drop_down.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/features/search product/model/product_filter.dart';
import 'package:sadhana_cart/features/search product/view model/filter_product_notifier.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/common repo/brand/brand_notifier.dart';

class FilterPanel extends ConsumerStatefulWidget {
  const FilterPanel({super.key});

  @override
  ConsumerState<FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends ConsumerState<FilterPanel> {
  var _currentRange = const RangeValues(0, 250000);
  double _minPrice = 0.0;
  double _maxPrice = 250000.0;

  late TextEditingController _minCtrl;
  late TextEditingController _maxCtrl;

  @override
  void initState() {
    super.initState();
    _minCtrl = TextEditingController();
    _maxCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  String? _selectedGender;
  String? _selectedBrand;
  String? _selectedSize;
  double? _selectedRating;
  bool _initialized = false; // track whether UI controls were initialized from provider

  void _clearFilters() {
    setState(() {
      _currentRange = RangeValues(_minPrice, _maxPrice);
      _minCtrl.text = _minPrice.round().toString();
      _maxCtrl.text = _maxPrice.round().toString();
      _selectedGender = null;
      _selectedBrand = null;
      _selectedSize = null;
      _selectedRating = null;
    });
    ref.read(filterCategoryProvider.notifier).state = null;
    ref.read(productFilterProvider.notifier).state = ProductFilter.empty;
    ref.read(isFilterAppliedProvider.notifier).state = false;
    ref.read(filterPanelProvider.notifier).state = false;
    log("🔍 Cleared all filters");
  }

  @override
  Widget build(BuildContext context) {
    final rawBrands = ref.watch(brandProvider);
    final toggle = ref.watch(filterPanelProvider);
    final categorySearch = ref.watch(filterCategoryProvider);
    final categoriesAsync = ref.watch(categoryAsyncProvider);
    final products = ref.watch(productProvider);
    final Size size = MediaQuery.of(context).size;
    final currentFilter = ref.watch(productFilterProvider);

    // If there are no loaded products yet, show a loader in the panel and avoid computing filters
    if (products.isEmpty) {
      return AnimatedPositioned(
        duration: const Duration(milliseconds: 300),
        top: 0,
        bottom: 0,
        right: toggle ? 0 : -size.width * 0.7,
        width: size.width * 0.7,
        child: Material(
          elevation: 16,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            bottomLeft: Radius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: const Center(child: Loader()),
          ),
        ),
      );
    }

    // Build dynamic option sets
    final uniqueBrandsMap = <String, String>{};
    for (final b in rawBrands) {
      if (b.name.trim().isNotEmpty) {
        uniqueBrandsMap.putIfAbsent(b.name.trim().toLowerCase(), () => b.name.trim());
      }
    }
    
    final genderSet = <String>{};
    final sizeSet = <String>{};
    for (final p in products) {
      if ((p.gender ?? '').isNotEmpty) genderSet.add(p.gender!.trim());
      if (p.sizeoptions != null) {
        for (final s in p.sizeoptions!) {
          if (s.toString().trim().isNotEmpty) sizeSet.add(s.toString().trim());
        }
      }
      if (p.sizevariants != null) {
        for (final v in p.sizevariants!) {
          if (v.size.trim().isNotEmpty) sizeSet.add(v.size.trim());
        }
      }
    }
    
    // Sort and ensure case-insensitive uniqueness
    final brands = uniqueBrandsMap.values.toList()..sort();
    
    final uniqueGendersMap = <String, String>{};
    for (final g in genderSet) {
      uniqueGendersMap.putIfAbsent(g.toLowerCase(), () => g);
    }
    final genders = uniqueGendersMap.values.toList()..sort();
    final sizes = sizeSet.toList()..sort();

    // compute price bounds from available products
    if (products.isNotEmpty) {
      double minP = double.infinity;
      double maxP = 0.0;
      for (final p in products) {
        final price = (p.offerprice ?? p.price ?? 0).toDouble();
        if (price < minP) minP = price;
        if (price > maxP) maxP = price;
      }
      if (minP == double.infinity) minP = 0.0;
      // ensure some padding
      _minPrice = minP.floorToDouble();
      _maxPrice = (maxP <= _minPrice) ? (_minPrice + 1000) : maxP.ceilToDouble();
    } else {
      _minPrice = 0.0;
      _maxPrice = 5000.0;
    }

    // Ensure current slider values are within new computed bounds to avoid RangeSlider assertions
    {
      double s = _currentRange.start;
      double e = _currentRange.end;
      s = s.clamp(_minPrice, _maxPrice);
      e = e.clamp(_minPrice, _maxPrice);
      if (s > e) {
        _currentRange = RangeValues(_minPrice, _maxPrice);
      } else {
        _currentRange = RangeValues(s, e);
      }
    }

    // When the panel opens, initialize control values from the current filter so UI reflects applied filters
    if (toggle && !_initialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _initialized = true;
          // initialize range
          final minP = currentFilter.minPrice?.toDouble() ?? _minPrice;
          final maxP = (currentFilter.maxPrice != null && currentFilter.maxPrice!.toDouble().isFinite)
              ? currentFilter.maxPrice!.toDouble()
              : _maxPrice;
          _currentRange = RangeValues(minP.clamp(_minPrice, _maxPrice), maxP.clamp(_minPrice, _maxPrice));
          _minCtrl.text = _currentRange.start.round().toString();
          _maxCtrl.text = _currentRange.end.round().toString();
          // initialize other controls
          _selectedGender = currentFilter.gender;
          _selectedBrand = currentFilter.brand;
          _selectedSize = currentFilter.size;
          _selectedRating = currentFilter.minRating;
        });
      });
    }
    // Reset initialized flag when panel is closed so next open re-syncs
    if (!toggle && _initialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() {
          _initialized = false;
        });
      });
    }

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 300),
      top: 0,
      bottom: 0,
      right: toggle ? 0 : -size.width * 0.7,
      width: size.width * 0.7,
      child: Material(
        elevation: 16,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          bottomLeft: Radius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Theme.of(context).dividerColor, width: 2),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filters',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => ref
                          .read(filterPanelProvider.notifier)
                          .state = false,
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // SCROLLABLE CONTENT
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // PRICE
                        const Text(
                          "Price",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(trackHeight: 2),
                          child: RangeSlider(
                            values: _currentRange,
                            min: _minPrice,
                            max: _maxPrice,
                            divisions: ((_maxPrice - _minPrice) > 0) ? 100 : null,
                            activeColor: Theme.of(context).colorScheme.primary,
                            labels: RangeLabels(
                              "₹${_currentRange.start.round()}",
                              "₹${_currentRange.end.round()}",
                            ),
                            onChanged: (values) {
                              setState(() {
                                _currentRange = values;
                                _minCtrl.text = values.start.round().toString();
                                _maxCtrl.text = values.end.round().toString();
                              });
                            },
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            SizedBox(
                              width: 80,
                              child: TextField(
                                controller: _minCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(isDense: true, prefixText: '₹', contentPadding: EdgeInsets.all(8)),
                                onSubmitted: (val) {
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
                                },
                              ),
                            ),
                            SizedBox(
                              width: 80,
                              child: TextField(
                                controller: _maxCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(isDense: true, prefixText: '₹', contentPadding: EdgeInsets.all(8)),
                                onSubmitted: (val) {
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
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // CATEGORY
                        const Text(
                          "Category",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: size.height * 0.1,
                          child: categoriesAsync.when(
                            data: (data) {
                              if (data.isEmpty) {
                                return Center(
                                  child: Text(AppLocalizations.of(context)?.noCategoriesFound ?? 'No categories found'),
                                );
                              }
                              return CustomDropDown<String?>(
                                items: data
                                    .map(
                                      (e) => DropdownMenuItem<String?>(
                                    value: e.name,
                                    child: Text(e.name),
                                  ),
                                )
                                    .toSet()
                                    .toList(),
                                onChanged: (value) {
                                  ref
                                      .read(filterCategoryProvider.notifier)
                                      .state = value;
                                },
                                value: categorySearch,
                                labelText: "Category",
                                showBorder: true,
                              );
                            },
                            error: (e, s) =>
                                Center(child: Text(e.toString())),
                            loading: () => const Center(child: Loader()),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // GENDER
                        const Text(
                          "Gender",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: genders.isNotEmpty
                              ? genders.map((g) {
                                  final selected = _selectedGender == g;
                                  return ChoiceChip(
                                    label: Text(g),
                                    selected: selected,
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedGender = selected ? null : g;
                                      });
                                    },
                                  );
                                }).toList()
                              : [const Text('No options')],
                        ),
                        const SizedBox(height: 16),

                        // BRAND
                        const Text(
                          "Brand",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: brands.isNotEmpty
                              ? brands.map((b) {
                                  final selected = _selectedBrand == b;
                                  return ChoiceChip(
                                    label: Text(b),
                                    selected: selected,
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedBrand = selected ? null : b;
                                      });
                                    },
                                  );
                                }).toList()
                              : [const Text('No options')],
                        ),
                        const SizedBox(height: 16),

                        // SIZE
                        const Text(
                          "Size",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: sizes.isNotEmpty
                              ? sizes.map((s) {
                                  final selected = _selectedSize == s;
                                  return ChoiceChip(
                                    label: Text(s),
                                    selected: selected,
                                    onSelected: (_) {
                                      setState(() {
                                        _selectedSize = selected ? null : s;
                                      });
                                    },
                                  );
                                }).toList()
                              : [const Text('No options')],
                        ),
                        const SizedBox(height: 16),

                        // RATINGS
                        const Text(
                          "Ratings",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            "4★ & above",
                            "3★ & above",
                            "2★ & above",
                            "1★ & above",
                          ].map((r) {
                            final value = double.parse(r[0]);
                            final selected = _selectedRating == value;
                            return ChoiceChip(
                              label: Text(r),
                              selected: selected,
                              onSelected: (_) {
                                setState(() {
                                  _selectedRating = selected ? null : value;
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),


                      ],
                    ),
                  ),
                ),

                // CLEAR + APPLY
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _clearFilters,
                        child: const Text("Clear"),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: CustomElevatedButton(
                        onPressed: () {
                          final f = ProductFilter(
                            category: categorySearch,
                            minPrice: _currentRange.start,
                            maxPrice: _currentRange.end,
                            gender: _selectedGender,
                            brand: _selectedBrand,
                            size: _selectedSize,
                            minRating: _selectedRating,
                          );
                          ref.read(productFilterProvider.notifier).state = f;
                          // If rating filter is requested, fetch server-side filtered products
                          if (f.minRating != null) {
                            // reset and load server-filtered products
                            ref.read(filterProductsProvider.notifier).loadProducts(f, reset: true);
                          } else {
                            // reset server-side filtered products so it's not stale
                            ref.read(filterProductsProvider.notifier);
                          }
                          ref.read(isFilterAppliedProvider.notifier).state = true;
                          ref.read(filterPanelProvider.notifier).state = false;
                          log("🔍 Apply filters: category=$categorySearch, price=${_currentRange.start}-${_currentRange.end}, gender=$_selectedGender, brand=$_selectedBrand, size=$_selectedSize, rating=$_selectedRating");
                        },
                        child: const Text(
                          "Apply Filters",
                          style: customElevatedButtonTextStyle,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
