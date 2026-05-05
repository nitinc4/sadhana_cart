import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/customer/customer_model.dart';
import 'package:sadhana_cart/core/common%20repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/drawer_content.dart';
import 'package:sadhana_cart/features/profile/view%20model/user_notifier.dart';
import 'package:skeletonizer/skeletonizer.dart';

class CustomHomePageDrawer extends ConsumerWidget {
  const CustomHomePageDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(getCurrentUserProfile);
    final isLoggedIn = ref.watch(authNotifierProvider);

    return Drawer(
      backgroundColor: Colors.white,
      child: userAsync.when(
        // 🔹 Loading state → skeleton for logged-in only; guest drawer stays tappable
        loading: () => isLoggedIn
            ? Skeletonizer(
                enabled: true,
                child: DrawerContent(isLoggedIn: true),
              )
            : DrawerContent(isLoggedIn: false),

        // 🔹 Error state → show guest drawer
        error: (_, __) => DrawerContent(
          isLoggedIn: false,
        ),

        // 🔹 Data state
        data: (user) {
          // ✅ Logged in user
          if (isLoggedIn && user is CustomerModel) {
            return DrawerContent(
              isLoggedIn: isLoggedIn, // Pass the required parameter
              user: user,
            );
          }

          // ✅ Guest user (not logged in)
          return DrawerContent(
            isLoggedIn: false, // Pass the required parameter
          );
        },
      ),
    );
  }
}
