import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/features/auth/view/otp/otp_login_page.dart';
import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';
import 'package:sadhana_cart/features/profile/widget/edit_profile_settings.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/main.dart';

import 'package:skeletonizer/skeletonizer.dart';

class ProfileCard extends ConsumerWidget {
  const ProfileCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Force rebuild on locale change so AppLocalizations.of(context) updates
    ref.watch(localeProvider);
    final userAsync = ref.watch(getCurrentUserProfile);
    final size = MediaQuery.of(context).size;
    final avatarSize = size.height * 0.095;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;



    return Skeletonizer(
      enabled: userAsync.isLoading,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? theme.colorScheme.surface : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: theme.shadowColor.withOpacity(isDark ? 0.3 : 0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: userAsync.when(
            loading: () => const _ProfileSkeleton(),
            error: (_, _) => Text(AppLocalizations.of(context)!.failedToLoad, style: TextStyle(color: theme.colorScheme.onSurface)),
            data: (user) {
              if (user == null) {
                return _GuestView(context, theme);
              }
              return _UserView(context, user, avatarSize, theme);
            },
          ),
        ),
      ),
    );
  }
}

/* ------------------ USER VIEW ------------------ */

Widget _UserView(BuildContext context, dynamic user, double avatarSize, ThemeData theme) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(
            height: avatarSize * 1.1,
            width: avatarSize * 1.1,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: theme.colorScheme.primary.withOpacity(0.15), width: 3),
              boxShadow: [
                BoxShadow(color: theme.shadowColor.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: ClipOval(
              child: user.profileImage != null && user.profileImage!.isNotEmpty
                  ? CachedNetworkImage(
                imageUrl: user.profileImage!,
                fit: BoxFit.cover,
                placeholder: (_, _) => const Loader(),
                errorWidget: (_, _, ___) =>
                    Image.asset(AppImages.noProfile, fit: BoxFit.cover),
              )
                  : Image.asset(AppImages.noProfile, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name ?? "User",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 22, letterSpacing: -0.5, color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email ?? "",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6), fontSize: 13),
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () {
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute(
                        builder: (_) => EditProfileSettings(
                          name: user.name ?? "",
                          contactNo: user.contactNo ?? 0,
                          profileImage: user.profileImage ?? "",
                          gender: _safeGender(user.gender),
                          email: user.email ?? "",
                          createdAt: user.createdAt,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_outlined, size: 16, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          AppLocalizations.of(context)!.editProfile,
                          style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w700, fontSize: 13),
                        )
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

/* ------------------ SAFE GENDER ------------------ */

String _safeGender(String? gender) {
  if (gender == "Male" || gender == "Female" || gender == "Other") {
    return gender!;
  }
  return "Male"; // default safe value
}

/* ------------------ GUEST VIEW ------------------ */

Widget _GuestView(BuildContext context, ThemeData theme) {
  return Row(
    children: [
      Container(
        height: 80,
        width: 80,
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.person, color: theme.colorScheme.primary, size: 40),
      ),
      const SizedBox(width: 18),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(AppLocalizations.of(context)!.guestUser, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 20, color: theme.colorScheme.onSurface)),
            const SizedBox(height: 4),
            Text(AppLocalizations.of(context)!.signInToContinue, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6), fontSize: 13)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  navigateTo(context: context, screen: const OtpLoginPage()),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                minimumSize: const Size(100, 36)
              ),
              child: Text(AppLocalizations.of(context)!.loginButton, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ],
        ),
      ),
    ],
  );
}

/* ------------------ SKELETON ------------------ */

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(radius: 32, backgroundColor: theme.colorScheme.onSurface.withOpacity(0.08)),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Container(width: 120, height: 12, color: theme.dividerColor.withOpacity(0.3)),
              const SizedBox(height: 8),
              Container(width: 80, height: 10, color: theme.dividerColor.withOpacity(0.24)),
            ],
          ),
        )
      ],
    );
  }
}
