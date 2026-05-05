// ignore_for_file: unnecessary_null_comparison

import 'dart:async';
import 'dart:developer' show log;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/features/search product/view model/search_and_filter_providers.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/helper/search_helper.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';

class AppSearchBar extends ConsumerStatefulWidget {
  final String? initialValue;
  final void Function(String)? onSubmitted;
  final TextEditingController? controller; // optional external controller
  final Widget? suffix; // optional suffix widget (e.g., VoiceSearchButton)

  const AppSearchBar({
    super.key,
    this.initialValue,
    this.onSubmitted,
    this.controller,
    this.suffix,
  });

  @override
  ConsumerState<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends ConsumerState<AppSearchBar> {
  late TextEditingController _controller;
  Timer? _debounce;
  String _current = '';
  VoidCallback? _externalListener;
  bool _suppressOverlayAfterSelect = false; // when true, overlay won't reopen until user clears input
  bool _showLoading = false;

  // Overlay related
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  final FocusNode _focusNode = FocusNode();
  List<String> _currentSuggestions = [];
  final GlobalKey _targetKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController(text: widget.initialValue ?? '');
    _current = _controller.text;

    // initialize provider with initial value
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(searchQueryProvider.notifier).state = _current.trim().toLowerCase();
    });

    // If using external controller, listen to its changes
    if (widget.controller != null) {
      _externalListener = () => _onChanged(_controller.text);
      _controller.addListener(_externalListener!);
    }

    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        // Delay removal slightly to allow tap events inside the overlay
        // (e.g., a list item tap) to be processed without the overlay
        // disappearing immediately when focus briefly changes.
        Future.delayed(const Duration(milliseconds: 120), () {
          if (!mounted) return;
          if (!_focusNode.hasFocus) _removeOverlay();
        });
      } else {
        // trigger overlay update when focusing back
        _updateOverlay();
      }
    });

    // Note: we don't call ref.listen here (not allowed). We will attach listeners in build().
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _current = value;
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      // Only update provider when user manually types; if suppressed (after selection)
      // we still propagate the query but keep overlay suppressed until cleared
      ref.read(searchQueryProvider.notifier).state = value.trim().toLowerCase();
      // after provider updates, the build will compute suggestions and update overlay
    });
    // Rebuild to update suffix icon visibility immediately (e.g., after voice input)
    if (mounted) setState(() {});
    // immediate overlay update for local suggestions
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateOverlay());

    // If the user cleared the input, remove suppression so suggestions can show again
    if (value.trim().isEmpty) {
      _suppressOverlayAfterSelect = false;
    }
  }

  void _createOverlay() {
    if (_overlayEntry != null) return;
    log('[SearchBar] Creating overlay');
    // Compute target size and offset before creating overlay
    final RenderBox? box = _targetKey.currentContext?.findRenderObject() as RenderBox?;
    final double targetWidth = box?.size.width ?? MediaQuery.of(context).size.width - 32;
    final double targetHeight = box?.size.height ?? 48.0;

    _overlayEntry = OverlayEntry(builder: (context) {
      // Non-blocking overlay: don't fill the screen. The CompositedTransformFollower
      // will position the dropdown directly under the target and only occupies the
      // space needed by the dropdown content so touches outside pass through.
      return CompositedTransformFollower(
        link: _layerLink,
        showWhenUnlinked: false,
        offset: Offset(0, targetHeight + 6), // place directly below the target
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 300),
            child: Container(
              // The dropdown width matches the actual target width measured
              width: targetWidth,
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 8),
                ],
              ),
              child: _showLoading
                  ? const SizedBox(
                      height: 60,
                      child: Center(child: Loader()),
                    )
                  : _currentSuggestions.isEmpty
                      ? const SizedBox.shrink()
                      : FocusScope(
                          // Prevent overlay children from requesting focus so the
                          // text field keeps focus while interacting with the list.
                          canRequestFocus: false,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              // If user taps the overlay background, keep focus on the text field
                              if (mounted) _focusNode.requestFocus();
                            },
                            child: ListView.separated(
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              itemCount: _currentSuggestions.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final item = _currentSuggestions[index];
                                return ListTile(
                                  dense: true,
                                  title: Text(item),
                                  leading: const Icon(Icons.history),
                                  onTap: () {
                                    // When a suggestion is tapped, fill the field and submit
                                    _controller.text = item;
                                    _controller.selection = TextSelection.fromPosition(TextPosition(offset: item.length));
                                    ref.read(searchQueryProvider.notifier).state = item.trim().toLowerCase();
                                    widget.onSubmitted?.call(item);
                                    // record to user search history
                                    try {
                                      final hist = ref.read(userSearchHistoryProvider);
                                      final updated = [item, ...hist.where((h) => h != item)].take(50).toList();
                                      ref.read(userSearchHistoryProvider.notifier).state = updated;
                                    } catch (_) {}
                                    // suppress overlay until user clears the input
                                    _suppressOverlayAfterSelect = true;
                                    _removeOverlay();
                                  },
                                );
                              },
                            ),
                          ),
                        ),
            ),
          ),
        ),
      );
    });

    Overlay.of(context).insert(_overlayEntry!);
    log('[SearchBar] Overlay inserted');
  }

  void _removeOverlay() {
    if (_overlayEntry != null) log('[SearchBar] Removing overlay');
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  void _updateOverlay() {
    if (!mounted) return;

    // If parent told us to dismiss overlay (e.g., user started scrolling), remove it
    final shouldDismiss = ref.read(searchOverlayDismissProvider);
    if (shouldDismiss) {
      _removeOverlay();
      // reset dismiss flag
      ref.read(searchOverlayDismissProvider.notifier).state = false;
      return;
    }

    final prefixIndex = ref.read(prefixIndexProvider);
    final localQuery = _controller.text.trim().toLowerCase();

    log('Updating overlay:');
    log('  localQuery: $localQuery');
    log('  focusNode.hasFocus: ${_focusNode.hasFocus}');
    log('  _suppressOverlayAfterSelect: $_suppressOverlayAfterSelect');
    log('  _currentSuggestions.length: ${_currentSuggestions.length}');
    log('  _overlayEntry: ${_overlayEntry != null}');

    // If overlay suppression is active (user selected a suggestion previously),
    // don't reopen the overlay until they clear the input (per user request).
    if (_suppressOverlayAfterSelect && localQuery.isNotEmpty) {
      // ensure overlay is removed
      _removeOverlay();
      _currentSuggestions = [];
      return;
    }

    List<String> localInstantSuggestions = [];
    if (localQuery.isNotEmpty && prefixIndex.isNotEmpty) {
      final tokens = localQuery.split(RegExp(r"\s+"));
      final last = tokens.isNotEmpty ? tokens.last : localQuery;
      final key = last.length <= 5 ? last : last.substring(0, 5);
      final fromIndex = prefixIndex[key] ?? [];
      if (fromIndex.isNotEmpty) {
        localInstantSuggestions = fromIndex.where((s) => s.toLowerCase().contains(localQuery)).toList();
        if (localInstantSuggestions.isEmpty) localInstantSuggestions = fromIndex.take(8).toList();
      } else {
        final localProducts = ref.read(productProvider);
        if (localProducts.isNotEmpty) {
          localInstantSuggestions = SearchHelper.getSuggestions(localQuery, localProducts, maxResults: 8, threshold: 0.72);
        }
      }
    }

    // remote suggestions if local empty
    final remoteAsync = ref.read(searchSuggestionsProvider(localQuery));
    List<String> remoteSuggestions = [];
    if (remoteAsync is AsyncData) {
      // Convert ProductModel objects to product names for display
      final data = remoteAsync.value;
      if (data is List) {
        remoteSuggestions = data!
            .map((item) {
              if (item is String) return item;
              // Assume it's a ProductModel with a name property
              return (item.name ?? '');
            })
            .where((name) => name.isNotEmpty)
            .cast<String>()
            .toList();
      }
    }

    final newSuggestions = localInstantSuggestions.isNotEmpty ? localInstantSuggestions : remoteSuggestions;
    final remoteLoading = remoteAsync is AsyncLoading;

    // Order suggestions: show short single-word tokens / categories / keywords first,
    // then full product names. Use productProvider to detect product full names.
    final productNamesSet = ref.read(productProvider).map((p) => (p.name ?? '').toLowerCase()).toSet();
    final List<String> wordSuggestions = [];
    final List<String> productSuggestions = [];
    for (final s in newSuggestions) {
      final sNorm = s.trim();
      if (sNorm.isEmpty) continue;
      if (productNamesSet.contains(sNorm.toLowerCase())) {
        if (!productSuggestions.contains(sNorm)) productSuggestions.add(sNorm);
      } else {
        if (!wordSuggestions.contains(sNorm)) wordSuggestions.add(sNorm);
      }
    }

    final orderedSuggestions = [...wordSuggestions, ...productSuggestions];

    // Decide whether to show a loading overlay (remote is still loading)
    _showLoading = (!_suppressOverlayAfterSelect && remoteLoading && newSuggestions.isEmpty && localQuery.isNotEmpty);

    if (!_focusNode.hasFocus || (orderedSuggestions.isEmpty && !_showLoading)) {
      _currentSuggestions = [];
      _removeOverlay();
      return;
    }

    _currentSuggestions = orderedSuggestions;
    if (_overlayEntry == null) {
      _createOverlay();
    } else {
      _overlayEntry!.markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _removeOverlay();
    _focusNode.dispose();
    if (widget.controller != null && _externalListener != null) {
      _controller.removeListener(_externalListener!);
    } else {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localeHint = AppLocalizations.of(context)!.searchHint;

    // compute immediate local suggestions quickly (used to decide overlay content)
    final localQuery = _controller.text.trim().toLowerCase();

    // Watch remote suggestions so build is triggered when they change; schedule
    // a post-frame overlay update so we update the overlay after the widget
    // tree has been rebuilt.
    ref.watch(searchSuggestionsProvider(localQuery));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateOverlay();
    });

    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        key: _targetKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              focusNode: _focusNode,
              controller: _controller,
              onChanged: _onChanged,
              onSubmitted: (v) {
                final q = v.trim();
                ref.read(searchQueryProvider.notifier).state = q.toLowerCase();
                widget.onSubmitted?.call(v);
                // record to user search history
                if (q.isNotEmpty) {
                  try {
                    final hist = ref.read(userSearchHistoryProvider);
                    final updated = [q, ...hist.where((h) => h != q)].take(50).toList();
                    ref.read(userSearchHistoryProvider.notifier).state = updated;
                  } catch (_) {}
                }
                _removeOverlay();
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: localeHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: widget.suffix ?? (_controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _controller.clear();
                          _onChanged('');
                          _removeOverlay();
                        },
                      )
                    : null),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

extension on Object {
  bool get isNotEmpty => this != null;
}
