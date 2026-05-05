import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sadhana_cart/core/common model/cart/cart_model.dart';
import 'package:sadhana_cart/core/common model/cart/cart_with_product.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common model/product/size_variant.dart';

class CartService {
  static const String user = 'users';
  static const String cart = 'cart';

  static String? _currentUserId() => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference? _userCartRef() {
    final uid = _currentUserId();
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection(user)
        .doc(uid)
        .collection(cart);
  }

  /// ---------------- ADD TO CART ----------------
  static Future<bool> addToCart(
      String? size, {
        required ProductModel product,
      }) async {
    try {
      final ref = _userCartRef();
      if (ref == null) {
        log("addToCart: no authenticated user");
        return false;
      }

      // IMPORTANT: product.productid must match the field in Firestore products
      final productId = product.productid; // e.g. "61143"
      if (productId == null || productId.trim().isEmpty) {
        log("addToCart: product.productid is null/empty");
        return false;
      }

      // check if same product already in cart (by productid field)
      final query = await ref
          .where("productid", isEqualTo: productId)
          .limit(1)
          .get();

      log("addToCart: existing cart docs for productid $productId = ${query.docs.length}");

      if (query.docs.isNotEmpty) {
        // update quantity
        final existing = CartModel.fromMap(
          query.docs.first.data() as Map<String, dynamic>,
        );

        final updated =
        existing.copyWith(quantity: existing.quantity + 1);

        await ref.doc(existing.cartId).update(updated.toMap());
        log("Cart updated: ${existing.cartId}");
      } else {
        // create new cart item
        final doc = ref.doc();

        final cartModel = CartModel(
          cartId: doc.id,
          customerId: _currentUserId()!,
          productid: productId, // same string as in products.productid
          quantity: 1,
          sizeVariant: SizeVariant(size: size ?? '', stock: 1),
        );

        await doc.set(cartModel.toMap());
        log("New cart added: ${doc.id} for productid $productId");
      }

      return true;
    } catch (e) {
      log("addToCart error: $e");
      return false;
    }
  }

  /// ---------------- FETCH CART (RAW) ----------------
  static Future<Set<CartModel>> fetchCart() async {
    try {
      final ref = _userCartRef();
      if (ref == null) return {};

      final snap = await ref.get();
      log("fetchCart: docs = ${snap.docs.length}");
      return snap.docs
          .map((e) => CartModel.fromMap(e.data() as Map<String, dynamic>))
          .toSet();
    } catch (e) {
      log("fetchCart error: $e");
      return {};
    }
  }

  /// ---------------- FETCH CART WITH PRODUCTS ----------------
  static Future<List<CartWithProduct>> fetchCartItemsWithProducts() async {
    try {
      final ref = _userCartRef();
      if (ref == null) {
        log("fetchCartItemsWithProducts: no authenticated user");
        return [];
      }

      final cartSnap = await ref.get();
      log("fetchCartItemsWithProducts: cart docs = ${cartSnap.docs.length}");

      if (cartSnap.docs.isEmpty) return [];

      // 1) Collect cart items and unique productids
      final List<CartModel> cartItemsList = cartSnap.docs
          .map((doc) => CartModel.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      final List<String> productIds = cartItemsList
          .map((e) => e.productid.trim())
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      if (productIds.isEmpty) return [];

      // 2) Batch fetch all relevant products (max 30 per query for whereIn)
      final Map<String, ProductModel> productMap = {};
      
      // Firestore whereIn has a limit of 30.
      for (var i = 0; i < productIds.length; i += 30) {
        final chunk = productIds.sublist(i, (i + 30 > productIds.length) ? productIds.length : i + 30);
        
        final prodQuery = await FirebaseFirestore.instance
            .collection('products')
            .where('productid', whereIn: chunk)
            .get();
            
        for (final d in prodQuery.docs) {
          try {
            final pMap = d.data();
            final pModel = ProductModel.fromMap(pMap);
            if (pModel.productid != null) {
              productMap[pModel.productid!] = pModel;
            }
          } catch (e) {
            log("Error parsing product in batch: $e");
          }
        }
      }

      // 3) Join Cart with Product
      final List<CartWithProduct> finalItems = [];
      for (final cartItem in cartItemsList) {
        final matchingProduct = productMap[cartItem.productid];
        if (matchingProduct != null) {
          finalItems.add(CartWithProduct(
            cart: cartItem,
            product: matchingProduct,
          ));
        } else {
          log("Product ${cartItem.productid} not found in productMap during join");
        }
      }

      log("fetchCartItemsWithProducts: final joined items count = ${finalItems.length}");
      return finalItems;
    } catch (e) {
      log("fetchCartItemsWithProducts error: $e");
      return [];
    }
  }

  /// ---------------- DELETE CART ITEM ----------------
  static Future<bool> deleteCart({required String cartId}) async {
    try {
      final ref = _userCartRef();
      if (ref == null) return false;

      if (cartId.trim().isEmpty) return false;

      await ref.doc(cartId).delete();
      log("Cart deleted: $cartId");
      return true;
    } catch (e) {
      log("deleteCart error: $e");
      return false;
    }
  }

  /// ---------------- CLEAR CART AFTER PAYMENT ----------------
  static Future<bool> removeAllPaidCartItems({
    required List<CartModel> cart,
  }) async {
    try {
      final ref = _userCartRef();
      if (ref == null) return false;

      for (final item in cart) {
        await ref.doc(item.cartId).delete();
        log("Deleted cart: ${item.cartId}");
      }
      return true;
    } catch (e) {
      log("removeAllPaidCartItems error: $e");
      return false;
    }
  }

  /// ---------------- WALLET ----------------
  static Future<double> getWalletBalance() async {
    try {
      final uid = _currentUserId();
      if (uid == null) return 0.0;

      final userDoc = await FirebaseFirestore.instance
          .collection(user)
          .doc(uid)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data() as Map<String, dynamic>;
        return (data['walletBalance'] ?? 0).toDouble();
      }
    } catch (e) {
      log("getWalletBalance error: $e");
    }
    return 0.0;
  }

  static Future<bool> updateWalletBalance(double newBalance) async {
    try {
      final uid = _currentUserId();
      if (uid == null) return false;

      await FirebaseFirestore.instance
          .collection(user)
          .doc(uid)
          .update({'walletBalance': newBalance});

      log("Wallet updated: $newBalance");
      return true;
    } catch (e) {
      log("updateWalletBalance error: $e");
      return false;
    }
  }

  /// ---------------- PLACE ORDER ----------------
  static Future<bool> placeOrder(List<CartWithProduct> cartItems) async {
    try {
      final uid = _currentUserId();
      if (uid == null) return false;

      final orderRef = FirebaseFirestore.instance
          .collection(user)
          .doc(uid)
          .collection('orders')
          .doc();

      await orderRef.set({
        'orderId': orderRef.id,
        'items': cartItems.map((e) => e.toMap()).toList(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      log("Order placed: ${orderRef.id}");
      return true;
    } catch (e) {
      log("placeOrder error: $e");
      return false;
    }
  }
}
