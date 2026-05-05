import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/order/order_model.dart';
import 'package:sadhana_cart/core/common model/order/order_state.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import '../../common services/order/order_service.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';

final orderProvider = StateNotifierProvider<OrderNotifier, OrderState>(
  (ref) => OrderNotifier(ref),
);

final currentOrderIdProvider = StateProvider<String?>((ref) => null);

class OrderNotifier extends StateNotifier<OrderState> {
  final Ref ref;
  OrderNotifier(this.ref) : super(OrderState.initial()) {
    // Ensure orders are fetched when the notifier is created
    fetchCustomOrderDetails();
  }

  List<OrderModel> allOrders = [];
  List<OrderModel> filterOrder = [];

  void addOrder({required OrderModel order}) async {
    state = state.copyWith(orders: [...state.orders, order]);
  }

  // Helper to normalize various timestamp types to DateTime
  DateTime? _toDate(dynamic value) {
    if (value == null) return null;
    try {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
      if (value is String) {
        final n = int.tryParse(value);
        if (n != null) return DateTime.fromMillisecondsSinceEpoch(n);
        return DateTime.tryParse(value);
      }
    } catch (_) {}
    return null;
  }

  void fetchCustomOrderDetails() async {
    try {
      state = state.copyWith(isLoading: true, orders: [], error: null);

      final orders = await OrderService.fetchCustomerOrderDetailsWithRef(ref);

      log('fetchCustomOrderDetails -> fetched ${orders.length} orders');

      // Sort newest first by createdAt (robust to multiple types)
      orders.sort((a, b) {
        try {
          final aDate = _toDate(a.createdAt);
          final bDate = _toDate(b.createdAt);
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate); // descending (newest first)
        } catch (e) {
          return 0;
        }
      });

      allOrders = orders;
      if (orders.isEmpty) {
        log('fetchCustomOrderDetails -> no orders found for current user');
      }
      state = state.copyWith(isLoading: false, orders: orders, error: null);
    } catch (e, st) {
      log('fetchCustomOrderDetails error: $e');
      log('Stacktrace: $st');
      state = state.copyWith(isLoading: false, error: e.toString(), orders: []);
    }
  }

  Future<void> savePurchasedProducts({
    required List<ProductModel> products,
    required AddressModel address,
    required String paymentMethod,
  }) async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      await OrderService.savePurchasedProducts(
        products: products,
        address: address,
        paymentMethod: paymentMethod,
      );

      state = state.copyWith(isLoading: false, error: null);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void filterOrderByStatus({required String query}) {
    if (query.toLowerCase() == 'all') {
      state = state.copyWith(orders: allOrders);
      return;
    }

    final filteredOrders = allOrders.where((order) {
      return order.orderStatus?.toLowerCase() == query.toLowerCase();
    }).toList();

    state = state.copyWith(orders: filteredOrders);
  }

  Future<void> updateOrderStatus({
    required String userId,
    required String orderId,
    required String apiStatus,
  }) async {
    try {
      log("updateOrderStatus called");
      log(
        "Params -> userId: $userId, orderId: $orderId, apiStatus: $apiStatus",
      );

      final ordersRef = FirebaseFirestore.instance.collection('users').doc(userId).collection('orders');

      // Prefer string match on 'orderId' field; try numeric fallback if needed for legacy data
      var querySnapshot = await ordersRef.where('orderId', isEqualTo: orderId).limit(1).get();
      if (querySnapshot.docs.isEmpty) {
        final orderIdNumber = int.tryParse(orderId);
        if (orderIdNumber != null) {
          querySnapshot = await ordersRef.where('orderId', isEqualTo: orderIdNumber).limit(1).get();
        }
      }

      if (querySnapshot.docs.isEmpty) {
        log("No order document found with orderId: $orderId under userId: $userId");
        return;
      }

      final doc = querySnapshot.docs.first;
      final docRef = ordersRef.doc(doc.id);

      await docRef.update({'orderStatus': apiStatus});
      log("Firestore update success -> orderId: $orderId, status: $apiStatus");

      log("Updating local allOrders list...");
      allOrders = allOrders.map((o) {
        if ((o.orderId).toString() == orderId) {
          log("Updating order in local list -> $orderId to status: $apiStatus");
          return o.copyWith(orderStatus: apiStatus);
        }
        return o;
      }).toList();

      allOrders.sort((a, b) {
        try {
          final aDate = _toDate(a.createdAt);
          final bDate = _toDate(b.createdAt);
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate);
        } catch (_) {
          return 0;
        }
      });

      state = state.copyWith(orders: allOrders);
      log("State updated successfully");
    } catch (e, st) {
      log("Error in updateOrderStatus: $e");
      log("Stacktrace: $st");
      state = state.copyWith(error: e.toString());
    }
  }
}