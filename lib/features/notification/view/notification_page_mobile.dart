import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/features/notification/widgets/notification_tile.dart';
import 'package:sadhana_cart/features/notification/view model/notification_notifier.dart';

class NotificationPageMobile extends ConsumerStatefulWidget {
  const NotificationPageMobile({super.key});

  @override
  ConsumerState<NotificationPageMobile> createState() =>
      _NotificationPageMobileState();
}

class _NotificationPageMobileState
    extends ConsumerState<NotificationPageMobile> {

  @override
  void initState() {
    super.initState();

    // ✅ Mark all notifications as read once page is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationProvider.notifier).markAllAsRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: Text(
                "Notifications",
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const NotificationTile(),
          ],
        ),
      ),
    );
  }
}
