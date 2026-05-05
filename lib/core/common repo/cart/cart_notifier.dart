import 'dart:developer' show log;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/cart/cart_model.dart';
import 'package:sadhana_cart/core/common model/cart/cart_state.dart';
import 'package:sadhana_cart/core/common model/cart/cart_with_product.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common services/cart/cart_service.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';

class CartNotifier extends StateNotifier<CartState> {
  final Ref ref;

  CartNotifier(this.ref) : super(CartState.initial()) {
    loadCart(); // ✅ only here
  }

  /// LOAD CART
  Future<void> loadCart() async {
    try {
      state = state.copyWith(isLoading: true, cart: []);

      final carts = await CartService.fetchCartItemsWithProducts();

      log("CART LOADED: ${carts.length}");

      state = state.copyWith(
        cart: [...carts],
        isLoading: false,
        error: null,
      );
    } catch (e) {
      log("LOAD CART ERROR: $e");
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
        cart: [],
      );
    }
  }

  /// ADD TO CART
  Future<void> addToCart({required ProductModel product, String? size}) async {
    ref.read(cartLoadingProvider.notifier).state = true;

    try {
      final bool success = await CartService.addToCart(size, product: product);

      if (success) {
        log("ADD TO CART SUCCESS");
        // 🔥 Trigger reload in background for snappier UI feedback
        loadCart(); 
      } else {
        log("ADD TO CART FAILED");
      }
    } catch (e) {
      log("ADD TO CART ERROR: $e");
    }

    ref.read(cartLoadingProvider.notifier).state = false;
  }

  /// REMOVE FROM CART
  Future<void> removeFromCart({required String cartId}) async {
    if (cartId.trim().isEmpty) {
      log("removeFromCart: cartId empty");
      return;
    }

    ref.read(cartLoadingProvider.notifier).state = true;

    try {
      final bool success = await CartService.deleteCart(cartId: cartId);

      if (success) {
        loadCart(); 
      }
    } catch (e) {
      log("REMOVE CART ERROR: $e");
    }

    ref.read(cartLoadingProvider.notifier).state = false;
  }

  /// INCREASE QUANTITY (LOCAL ONLY)
  void increaseQuantity({required CartModel cart}) {
    final index = state.cart.indexWhere((c) => c.cart.cartId == cart.cartId);
    if (index == -1) return;

    final current = state.cart[index];

    final maxStock = current.product.sizevariants!.isEmpty
        ? current.product.stock
        : current.product.sizevariants?[index].stock ?? 0;

    if (cart.quantity < maxStock!) {
      final updatedCart = cart.copyWith(quantity: cart.quantity + 1);

      final updatedItem = CartWithProduct(
        cart: updatedCart,
        product: current.product,
      );

      final updatedList = [...state.cart];
      updatedList[index] = updatedItem;

      state = state.copyWith(cart: updatedList);
    }
  }

  /// DECREASE QUANTITY (LOCAL ONLY)
  void decreaseQuantity({required CartModel cart}) {
    final index = state.cart.indexWhere((c) => c.cart.cartId == cart.cartId);
    if (index == -1 || cart.quantity <= 1) return;

    final current = state.cart[index];
    final updatedCart = cart.copyWith(quantity: cart.quantity - 1);

    final updatedItem = CartWithProduct(
      cart: updatedCart,
      product: current.product,
    );

    final updatedList = [...state.cart];
    updatedList[index] = updatedItem;

    state = state.copyWith(cart: updatedList);
  }

  /// TOTAL AMOUNT
  double getCartTotalAmount() {
    double total = 0.0;

    for (final cartWithProduct in state.cart) {
      final price = cartWithProduct.product.offerprice ?? 0.0;
      total += price * cartWithProduct.cart.quantity;
    }

    return total;
  }

  /// RESET CART AFTER PAYMENT
  Future<void> resetCart({required List<CartModel> cart}) async {
    try {
      final bool isSuccess =
      await CartService.removeAllPaidCartItems(cart: cart);

      if (isSuccess) {
        state = state.copyWith(cart: []);
      } else {
        state = state.copyWith(error: "Failed to reset cart");
      }
    } catch (e) {
      log("RESET CART ERROR: $e");
      state = state.copyWith(error: e.toString());
    }
  }

  /// CONFIRM PAYMENT
  Future<void> confirmPayment() async {
    try {
      final totalAmount = getCartTotalAmount();
      final walletBalance = await CartService.getWalletBalance();

      if (walletBalance < totalAmount) {
        state = state.copyWith(error: "Insufficient wallet balance");
        return;
      }

      final bool isWalletUpdated =
      await CartService.updateWalletBalance(walletBalance - totalAmount);

      if (!isWalletUpdated) {
        state = state.copyWith(error: "Failed to update wallet balance");
        return;
      }

      final bool isOrderPlaced =
      await CartService.placeOrder(state.cart);

      if (isOrderPlaced) {
        resetCart(cart: state.cart.map((e) => e.cart).toList());
      } else {
        state = state.copyWith(error: "Failed to place order");
      }
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  bool get hasError => state.error != null;
  String get errorMessage => state.error ?? "";
}

/// PROVIDER (FIXED — no double load)
final cartProvider =
StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref);
});
