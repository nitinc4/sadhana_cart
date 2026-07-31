import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common repo/cart/cart_notifier.dart';
import 'package:sadhana_cart/core/common model/product/size_variant.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common repo/category/category_notifier.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/geolocation_helper.dart';
import 'package:sadhana_cart/core/skeletonizer/cart_loader.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/features/wallet/provider/wallet_provider.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';

import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/features/auth/view/sign up/view/sign_in_mobile.dart';
import 'package:sadhana_cart/features/cart/widget/cart_tile.dart';
import 'package:sadhana_cart/features/cart/widget/check_out_details.dart';
import 'package:sadhana_cart/features/payment/view/payment_main_for_list_of_product.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';
import 'package:sadhana_cart/features/sub category/view/subcategory_page.dart';
import 'package:sadhana_cart/core/constants/razorpay_offer.dart';
import 'package:sadhana_cart/features/payment/controller/offer_provider.dart';
import 'package:sadhana_cart/features/home%20screen/model/custom_home_page_drawer.dart';
import 'package:sadhana_cart/core/themes/app_themes.dart';

class CartPageMobile extends ConsumerStatefulWidget {
  final PreferredSizeWidget? appBar;
  const CartPageMobile({super.key, this.appBar});

  @override
  ConsumerState<CartPageMobile> createState() => _CartPageMobileState();
}

class _CartPageMobileState extends ConsumerState<CartPageMobile> {
  AddressModel? _currentAddress;
  final _productsScrollKey = GlobalKey(); // to scroll "Shop Now" to products

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(productProvider.notifier).initializeProducts();
      final address = await GeolocationHelper.initialize();
      if (mounted) {
        setState(() => _currentAddress = address);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final userLogged = ref.watch(authNotifierProvider);
    final products = ref.watch(productProvider); // global list

    // ================= NOT LOGGED IN =================
    if (!userLogged) {
      return _GuestHome(
        address: _currentAddress,
        products: products,
      );
    }

    // ================= LOGGED IN =================
    if (cart.isLoading) {
      return const CartLoader();
    }

    // LOGGED IN + CART EMPTY → big empty state + real categories + products grid
    if (cart.cart.isEmpty) {
      return Scaffold(
        drawer: const CustomHomePageDrawer(),
        appBar: widget.appBar ??
            AppBar(
              title: Text(AppLocalizations.of(context)!.myCart),
            ),
        body: Container(
          decoration: AppThemes.getBackgroundGradient(context),
          child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Icon(
                Icons.shopping_cart_outlined,
                size: 96,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
              ),
              const SizedBox(height: 16),
              Text(
                AppLocalizations.of(context)!.yourCartIsEmpty,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                AppLocalizations.of(context)!.addItemsFromCategories,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 180,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    final ctx = _productsScrollKey.currentContext;
                    if (ctx != null) {
                      Scrollable.ensureVisible(
                        ctx,
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                      );
                    }
                  },
                  child: Text(
                    AppLocalizations.of(context)!.shopNow,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Popular Categories (real categories from categoryAsync)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  AppLocalizations.of(context)!.popularCategories,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 90,
                child: Consumer(
                  builder: (context, ref, _) {
                    final categoryAsyncValue = ref.watch(categoryAsyncProvider);
                    return categoryAsyncValue.when(
                      data: (categoryList) {
                        if (categoryList.isEmpty) {
                          return Center(
                            child: Text(
                              AppLocalizations.of(context)!.noCategories,
                            ),
                          );
                        }
                        return ListView.builder(
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          itemCount: categoryList.length,
                          itemBuilder: (context, index) {
                            final cat = categoryList[index];
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  height: 50,
                                  width: 50,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(50),
                                    border: Border.all(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                      width: 0.9,
                                    ),
                                  ),
                                  child: GestureDetector(
                                    onTap: () {
                                      navigateTo(
                                        context: context,
                                        screen: SubcategoryPage(
                                          categoryName: cat.name,
                                        ),
                                      );
                                    },
                                    child: ClipOval(
                                      child: CachedNetworkImage(
                                        imageUrl: cat.image,
                                        cacheKey: cat.id,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: 70,
                                  child: Text(
                                    cat.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withOpacity(0.7),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w300,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                      },
                      loading: () => const Center(child: Loader()),
                      error: (e, _) => Center(child: Text(e.toString())),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),

              // Products grid usable for Add to Cart
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  AppLocalizations.of(context)!.recommendedProducts,
                  key: _productsScrollKey,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (products.isEmpty)
                const Center(child: Loader())
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: products.length,
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.72,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return _ProductCardForLoggedIn(product: product);
                  },
                ),
            ],
          ),
        ),
        ),
      );
    }

    // LOGGED IN + CART HAS ITEMS → normal cart
    return Scaffold(
      drawer: const CustomHomePageDrawer(),
      appBar: widget.appBar,
      body: Container(
        decoration: AppThemes.getBackgroundGradient(context),
        child: Column(
          children: [
          Expanded(
            child: ListView.builder(
              itemCount: cart.cart.length,
              itemBuilder: (context, index) {
                final cw = cart.cart[index];
                final cartItem = cw.cart;
                final product = cw.product;

                final selectedSize = cartItem.sizeVariant ??
                    SizeVariant(size: '', color: '', stock: 0);
                final offerPrice = product.offerprice ?? 0.0;
                final quantity = cartItem.quantity;
                final priceForItem = offerPrice * quantity;

                return CartTile(
                  product: product,
                  cart: cartItem,
                  priceForItem: priceForItem,
                  selectedSize: selectedSize,
                );
              },
            ),
          ),
          Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Show shipping as free for testing and display original fee struck-through
                CheckOutDetails(
                  cartItems: cart.cart,
                  shippingFee: 100.0,
                  shippingFree: true,
                ),
                const SizedBox(height: 20),
                CustomElevatedButton(
                  child: const Text(
                    'Checkout',
                    style: customElevatedButtonTextStyle,
                  ),
                  onPressed: () {
                    final notifier = ref.read(cartProvider.notifier);
                    final model = ref.read(cartProvider); // Access the cart model

                    final products = model.cart
                        .map((e) => e.product)
                        .toList(); // Extract products from cart
                    final carts = model.cart
                        .map((e) => e.cart)
                        .toList(); // Extract cart items

                    // 🧮 Base cart total
                    final cartTotal =
                    notifier.getCartTotalAmount();

                    // 🪙 Wallet state
                    final useCoins =
                    ref.read(useCoinsProvider); // Check if wallet coins are used
                    final usedCoins =
                    ref.read(usedCoinsProvider); // Get the number of used coins

                    // ✅ Final amount = same subtotal user sees
                    final finalAmount =
                    useCoins ? (cartTotal - usedCoins) : cartTotal;

                    // Navigate to PaymentMainForListOfProduct page with the required data
                    navigateTo(
                      context: context,
                      screen: PaymentMainForListOfProduct(
                        products: products,
                        cart: carts,
                        totalAmount:
                        finalAmount < 0 ? 0 : finalAmount, // Ensure non-negative total
                        shippingCharges: 0.0, // Default shipping charges
                        selectedSizeIndex:
                        null, // No size selected by default
                      ),
                    );
                    // Set default Razorpay offer id into provider if configured
                    try {
                      if (DEFAULT_RAZORPAY_OFFER_ID != null && DEFAULT_RAZORPAY_OFFER_ID!.trim().isNotEmpty) {
                        final current = ref.read(razorpayOfferIdProvider);
                        // Only set default if not already set by the user
                        if ((current == null || current.trim().isEmpty) && isValidRazorpayOfferId(DEFAULT_RAZORPAY_OFFER_ID)) {
                          ref.read(razorpayOfferIdProvider.notifier).state = DEFAULT_RAZORPAY_OFFER_ID!.trim();
                        }
                      }
                    } catch (_) {}
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

/// ---------------- GUEST HOME (not logged in) ----------------

class _GuestHome extends StatelessWidget {
  final AddressModel? address;
  final List<ProductModel> products;

  const _GuestHome({
    required this.address,
    required this.products,
  });

  @override
  Widget build(BuildContext context) {
    final int itemCount =
    products.length > 20 ? 20 : products.length; // limit to 20

    return Scaffold(
      drawer: const CustomHomePageDrawer(),
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Icon(Icons.person, color: Theme.of(context).colorScheme.onPrimary),
            ),
            const SizedBox(width: 8),
            Text(AppLocalizations.of(context)!.sadhanaCart),
          ],
        ),
        actions: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 18),
              const SizedBox(width: 4),
              Text(
                address?.city.isNotEmpty == true
                    ? address!.city
                    : AppLocalizations.of(context)!.detecting,
              ),
              const SizedBox(width: 16),
            ],
          ),
        ],
      ),
      body: Container(
        decoration: AppThemes.getBackgroundGradient(context),
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark 
                    ? Colors.amber.withOpacity(0.12) 
                    : const Color(0xFFFFF6D8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context)!.letsBeginShopping,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () {
                      navigateTo(
                        context: context,
                        screen: const SignInMobile(),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).brightness == Brightness.dark 
                            ? Colors.amber.withOpacity(0.2) 
                            : const Color(0xFFFFE39C),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Text(
                            AppLocalizations.of(context)!.getFirstOrderDiscount,
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          const Icon(Icons.arrow_forward_ios, size: 14),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).brightness == Brightness.dark 
                      ? Theme.of(context).colorScheme.primary 
                      : const Color(0xFF2E7D32),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  navigateTo(
                    context: context,
                    screen: const SignInMobile(),
                  );
                },
                child: Text(
                  AppLocalizations.of(context)!.loginToShop,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),
            Text(
              AppLocalizations.of(context)!.recommendedForYou,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            SizedBox(
              height: 210,
              child: products.isEmpty
                  ? const Center(child: Loader())
                  : ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                itemCount: itemCount,
                separatorBuilder: (_, __) =>
                const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final product = products[index];
                  return _GuestProductCard(product: product);
                },
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

/// ---------------- CARDS ----------------

class _GuestProductCard extends StatelessWidget {
  final ProductModel product;
  const _GuestProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final name = product.name ?? '';
    final price = product.offerprice ?? product.price ?? 0.0;
    final imageUrl = (product.images != null && product.images!.isNotEmpty)
        ? product.images!.first
        : null;

    return GestureDetector(
      onTap: () {
        navigateTo(context: context, screen: const SignInMobile());
      },
      child: _BaseProductCard(
        imageUrl: imageUrl,
        name: name,
        price: price,
        buttonLabel: AppLocalizations.of(context)!.addToCart,
        onButtonPressed: () {
          navigateTo(context: context, screen: const SignInMobile());
        },
      ),
    );
  }
}

class _ProductCardForLoggedIn extends ConsumerWidget {
  final ProductModel product;
  const _ProductCardForLoggedIn({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = product.name ?? '';
    final price = product.offerprice ?? product.price ?? 0.0;
    final imageUrl = (product.images != null && product.images!.isNotEmpty)
        ? product.images!.first
        : null;

    return _BaseProductCard(
      imageUrl: imageUrl,
      name: name,
      price: price,
      buttonLabel: AppLocalizations.of(context)!.addToCart,
      onButtonPressed: () {
        // adapt this to your real signature in cart_notifier.dart
        ref.read(cartProvider.notifier).addToCart(product: product);
      },
    );
  }
}

class _BaseProductCard extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final num price;
  final String buttonLabel;
  final VoidCallback onButtonPressed;

  const _BaseProductCard({
    required this.imageUrl,
    required this.name,
    required this.price,
    required this.buttonLabel,
    required this.onButtonPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 160,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.06),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Center(
              child: imageUrl == null
                  ? const Icon(Icons.shopping_bag_outlined, size: 40)
                  : Image.network(imageUrl!, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            '₹${price.toStringAsFixed(0)}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.secondary,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onButtonPressed,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 6),
                backgroundColor: Theme.of(context).colorScheme.primary,
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                buttonLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ignore: unused_element
class _CategoryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _CategoryChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Chip(
      avatar: Icon(
        icon,
        size: 18,
        color: theme.colorScheme.onSurface.withOpacity(0.8),
      ),
      label: Text(label, style: theme.textTheme.bodySmall),
      backgroundColor: theme.colorScheme.surface,
    );
  }
}
