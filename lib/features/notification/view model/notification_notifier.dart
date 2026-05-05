import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:sadhana_cart/core/common model/notification/notification_model.dart';

final notificationProvider =
StateNotifierProvider<NotificationNotifier, List<NotificationModel>>((ref) {
  return NotificationNotifier();
});

class NotificationNotifier extends StateNotifier<List<NotificationModel>> {
  NotificationNotifier() : super([]) {
    _loadNotifications();
  }

  final Box<NotificationModel> _box =
  Hive.box<NotificationModel>('notificationBox');

  // ---------------- LOAD ----------------

  void _loadNotifications() {
    state = _box.values.toList().reversed.toList();
  }

  // ---------------- ADD ----------------

  void addNotification(NotificationModel notification) {
    _box.add(notification);
    _loadNotifications();
  }

  // ---------------- READ / UNREAD ----------------

  void markAsRead(int index) {
    if (index < 0 || index >= state.length) return;

    final notification = state[index];
    if (notification.isRead) return;

    notification.isRead = true;
    notification.save(); // ✅ persist
    _loadNotifications();
  }

  void markAllAsRead() {
    for (final notification in state) {
      if (!notification.isRead) {
        notification.isRead = true;
        notification.save();
      }
    }
    _loadNotifications();
  }

  // ---------------- DELETE ----------------

  void deleteNotification(NotificationModel notification) async {
    await notification.delete(); // ✅ delete by identity
    _loadNotifications();
  }


  void clearAll() {
    _box.clear();
    _loadNotifications();
  }

  // ---------------- COUNT ----------------

  int get unreadCount =>
      state.where((notification) => !notification.isRead).length;
}
