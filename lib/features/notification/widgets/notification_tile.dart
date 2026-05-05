import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/features/notification/view model/notification_notifier.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class NotificationTile extends ConsumerWidget {
  const NotificationTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationProvider);
    final Size size = MediaQuery.of(context).size;

    if (notifications.isEmpty) {
      return const Expanded(
        child: Center(child: Text("No Notifications")),
      );
    }

    return Expanded(
      child: ListView.builder(
        itemCount: notifications.length,
        physics: const ClampingScrollPhysics(),
        itemBuilder: (context, index) {
          final notify = notifications[index];
          final isRead = notify.isRead;

          return GestureDetector(
            onTap: () {
              // ✅ MARK AS READ
              ref
                  .read(notificationProvider.notifier)
                  .markAsRead(index);

              // ✅ NAVIGATE
              navigateWithRoute(
                context: context,
                screenPath: notify.screen,
              );
            },
            child: Container(
              margin: const EdgeInsets.all(8),
              height: size.height * 0.1,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Slidable(
                direction: Axis.horizontal,
                endActionPane: ActionPane(
                  motion: const BehindMotion(),
                  children: [
                    SlidableAction(
                      icon: Icons.delete,
                      label: AppLocalizations.of(context)!.delete,
                      backgroundColor: AppColor.onboardButtonColor,
                      borderRadius: BorderRadius.circular(12),
                      onPressed: (_) {
                        ref
                            .read(notificationProvider.notifier)
                            .deleteNotification(notify);
                      },
                    ),
                  ],
                ),
                child: ListTile(
                  leading: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(
                        AppImages.appLogo,
                        height: 40,
                        width: 40,
                      ),
                      // 🔵 UNREAD DOT
                      if (!isRead)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            height: 10,
                            width: 10,
                            decoration: const BoxDecoration(
                              color: Colors.blue,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Text(
                    notify.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight:
                      isRead ? FontWeight.w400 : FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    notify.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                      isRead ? Colors.grey : Colors.black54,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
