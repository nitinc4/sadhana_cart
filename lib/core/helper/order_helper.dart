import 'dart:developer';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/notification/notification_model.dart';
import 'package:sadhana_cart/core/service/notification_service.dart';
import 'package:sadhana_cart/features/notification/view model/notification_notifier.dart';

class OrderHelper {
  static void sendOrderPlacedNotification({
    required WidgetRef ref,
    required String orderId,
    required String paymentMethod,
  }) async {
    final title = "Order Placed ✅";
    final isCod = paymentMethod.toUpperCase() == "COD" || paymentMethod.toLowerCase() == "cash";
    
    final body = isCod
        ? "Your Cash on Delivery order has been placed successfully. Order ID: $orderId"
        : "Your online payment was successful and your order has been placed. Order ID: $orderId";

    try {
      // 1. Add to in-app notification list (Hive)
      ref.read(notificationProvider.notifier).addNotification(
            NotificationModel(
              title: title,
              body: body,
              date: DateTime.now().toIso8601String(),
              screen: '/orders',
            ),
          );
    } catch (e) {
      log('Failed to add in-app notification: $e');
    }

    try {
      // 2. Show local push notification
      await NotificationService.sendLocalNotificationWithRetry(
        title: title,
        body: body,
        payload: '/orders',
      );
    } catch (e) {
      log('Local notification failed: $e');
    }
  }
}
