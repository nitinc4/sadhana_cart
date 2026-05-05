import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/product_grid_loader.dart';
import 'package:sadhana_cart/features/home%20screen/model/custom_home_page_drawer.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/all_products_tile.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/banner_list_mobile.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/categories_list_mobile.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/featured_product_tile.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/recommanded_product_tile.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/recently_viewed_products.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/brands_section.dart';
import 'package:sadhana_cart/features/notification/view%20model/notification_notifier.dart';
import 'package:sadhana_cart/features/notification/view/notification_page_mobile.dart';
import 'package:sadhana_cart/core/common%20repo/product/product_notifier.dart';
import 'package:sadhana_cart/features/search%20product/view/search_product_mobile.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/main.dart';
import 'package:sadhana_cart/features/splash/view/splash_page_mobile.dart';
import 'package:sadhana_cart/features/offline/view/offline_page.dart';

class HomePageMobile extends ConsumerStatefulWidget {
  const HomePageMobile({super.key});

  @override
  ConsumerState<HomePageMobile> createState() => _HomePageMobileState();
}

class _HomePageMobileState extends ConsumerState<HomePageMobile> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(productProvider.notifier).initializeProducts();
    });

    _scrollController.addListener(() {
      final notifier = ref.read(productProvider.notifier);
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          !notifier.isLoading &&
          notifier.hasMore) {
        notifier.fetchNextProducts();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productProvider);
    final notifier = ref.read(productProvider.notifier);
    final notifications = ref.watch(notificationProvider);
    final unreadCount = notifications.where((n) => !n.isRead).length;

    // Dark mode flag and adaptive colors
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayColor = isDark
        ? Colors.black.withOpacity(0.6)
        : Colors.white.withOpacity(0.80);
    final searchBg = isDark ? Colors.grey[850] : Colors.white;
    final searchBorderColor = isDark
        ? Colors.grey.shade700
        : Colors.grey.shade300;
    final searchIconBg = isDark
        ? Colors.blueGrey.shade700
        : Colors.blue.shade50;
    final searchIconColor = isDark ? Colors.white : Colors.blue;
    final sidePadding = 16.0; // horizontal side padding for the page

    final _ =
        Theme.of(context).appBarTheme.backgroundColor ??
        (isDark ? Colors.black : AppColor.pureWhite);

    return Scaffold(
      drawer: const CustomHomePageDrawer(),
      appBar: AppBar(
        backgroundColor: AppColor.primaryColor,
        centerTitle: true,
        elevation: 0,
        title: Text(
          AppLocalizations.of(context)!.appTitle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                navigateTo(
                  context: context,
                  screen: const NotificationPageMobile(),
                );
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.notifications, color: Colors.white),

                  if (unreadCount > 0)
                    Positioned(
                      top: 2,
                      right: 2,
                      child: Container(
                        height: 18,
                        width: 18,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          unreadCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),
        ],
      ),

      body: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black, Colors.grey[900]!],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFE6F7FF), Color(0xFFBEE8FF)],
                ),
        ),
        child: Container(
          color: overlayColor, // adaptive glass overlay
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: sidePadding,
            ), // add side padding
            child: Column(
              children: [
                const SizedBox(height: 10),

                const CategoriesListMobile(),
                const SizedBox(height: 12),

                // Search bar
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    navigateTo(
                      context: context,
                      screen: const SearchProductMobile(),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: searchBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: searchBorderColor),
                      boxShadow: [
                        BoxShadow(
                          color: isDark
                              ? Colors.black.withOpacity(0.4)
                              : Colors.black.withOpacity(0.03),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: searchIconBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.search,
                            color: searchIconColor,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context)!.searchHint,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isDark ? Colors.white70 : Colors.grey,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Scrollable area (slivers must be inside a CustomScrollView)
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      // Quick internet check before attempting refresh; if offline, navigate to OfflinePage
                      Future<bool> checkInternet({
                        Duration timeout = const Duration(seconds: 4),
                      }) async {
                        try {
                          final uri = Uri.parse(
                            'https://www.google.com/generate_204',
                          );
                          final httpClient = HttpClient();
                          httpClient.connectionTimeout = timeout;
                          final request = await httpClient
                              .getUrl(uri)
                              .timeout(timeout);
                          final response = await request.close().timeout(
                            timeout,
                          );
                          httpClient.close(force: true);
                          if (response.statusCode == 204) return true;
                        } catch (_) {}

                        try {
                          final lookup = await InternetAddress.lookup(
                            'google.com',
                          ).timeout(timeout);
                          if (lookup.isNotEmpty &&
                              lookup.first.rawAddress.isNotEmpty)
                            return true;
                        } catch (_) {}

                        try {
                          final fsLookup = await InternetAddress.lookup(
                            'firestore.googleapis.com',
                          ).timeout(const Duration(seconds: 2));
                          if (fsLookup.isNotEmpty &&
                              fsLookup.first.rawAddress.isNotEmpty)
                            return true;
                        } catch (_) {}

                        return false;
                      }

                      final hasInternet = await checkInternet();
                      if (!hasInternet) {
                        // replace entire stack with OfflinePage
                        if (navigatorKey.currentState != null) {
                          navigatorKey.currentState!.pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => OfflinePage(
                                onRetry: () async {
                                  final ok = await checkInternet();
                                  if (ok) {
                                    navigatorKey.currentState?.pushReplacement(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const SplashPageMobile(),
                                      ),
                                    );
                                  } else {
                                    if (navigatorKey.currentState?.context !=
                                        null) {
                                      final ctx =
                                          navigatorKey.currentState!.context;
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        const SnackBar(
                                          content: Text('Still offline'),
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                              fullscreenDialog: true,
                              settings: const RouteSettings(name: 'offline'),
                            ),
                            (route) => false,
                          );
                        }
                        return;
                      }

                      await ref
                          .read(productProvider.notifier)
                          .refreshProducts();
                      ref.invalidate(getFutureproductProvider);
                      ref.invalidate(topRatedProductsProvider);
                    },
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: 10)),

                        const SliverToBoxAdapter(child: BannerListMobile()),
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),

                        // Brands Section
                        const BrandsSection(),

                        // Recently Viewed Products
                        const RecentlyViewedProducts(),

                        // Featured Products - no extra padding
                        const SliverToBoxAdapter(
                          child: SizedBox(
                            width: double.infinity,
                            child: FeaturedProductTile(),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),

                        const SliverToBoxAdapter(
                          child: RecommandedProductTile(),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),

                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 0.0,
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.allProducts,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.white
                                    : const Color.fromARGB(255, 35, 33, 159),
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),

                        SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: sidePadding,
                          ), // apply same side padding to grid
                          sliver: SliverGrid(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                if (index < products.length) {
                                  final product = products[index];
                                  return AllProductsTile(product: product);
                                } else {
                                  return const ProductGridLoader();
                                }
                              },
                              childCount:
                                  products.length + (notifier.hasMore ? 1 : 0),
                            ),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  mainAxisSpacing: 5,
                                  crossAxisSpacing: 2,
                                  childAspectRatio: 0.65,
                                ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
