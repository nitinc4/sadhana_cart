import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/auth service/auth_service.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/recommendation_helper.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/favorites/view/favorite_page_mobile.dart';
import 'package:sadhana_cart/features/onboard/view/onboard_page_mobile.dart';
import 'package:sadhana_cart/features/order/widgets/my orders/view/my_orders_page.dart';
import 'package:sadhana_cart/features/profile/widget/address/view/user_address_page.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

class AdditionalInfoCard extends ConsumerWidget {
  const AdditionalInfoCard({super.key});

  bool _isLoggedIn() {
    return FirebaseAuth.instance.currentUser != null;
  }

  // ---------- HELP CENTER SHEET ----------
  Future<void> _showHelpCenter(BuildContext context) async {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: theme.colorScheme.surface,
      builder: (ctx) {
        final t = Theme.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: t.dividerColor,
                  borderRadius: BorderRadius.circular(50),
                ),
              ),
              Row(
                children: [
                  Icon(Icons.headset_mic_rounded, color: t.colorScheme.primary, size: 24),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context)!.helpCenter,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: t.colorScheme.onSurface)),
                ],
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(AppLocalizations.of(context)!.assistiveWeAreHappy,
                    style: TextStyle(fontSize: 12.5, color: t.colorScheme.onSurface.withOpacity(0.8))),
              ),
              const SizedBox(height: 14),
              _helpTile(
                ctx,
                icon: Icons.call,
                title: AppLocalizations.of(context)!.callUs,
                value: "+91 93535 50877",
                onTap: () async {
                  final uri = Uri(scheme: 'tel', path: '+919353550877');
                  if (await canLaunchUrl(uri)) await launchUrl(uri);
                },
              ),
              _helpTile(
                ctx,
                icon: Icons.email,
                title: AppLocalizations.of(context)!.mailUs,
                value: "support@sadhanacart.com",
                onTap: () async {
                  final uri = Uri(scheme: 'mailto', path: 'support@sadhanacart.com');
                  if (await canLaunchUrl(uri)) await launchUrl(uri);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  static Widget _helpTile(BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title, style: TextStyle(color: theme.colorScheme.onSurface)),
      subtitle: Text(value, style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7))),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggedIn = _isLoggedIn();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isLoggedIn) ...[
            Text('Account Settings', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1.0)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? theme.colorScheme.surface : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: theme.shadowColor.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 15, offset: const Offset(0, 5))],
              ),
              child: Column(
                children: [
                  _customTile(
                    context: context,
                    icon: Icons.location_on_outlined,
                    text: AppLocalizations.of(context)!.savedAddresses,
                    onTap: () => navigateTo(context: context, screen: const UserAddressPage()),
                  ),
                  _divider(context),
                  _customTile(
                    context: context,
                    icon: Icons.history_outlined,
                    text: AppLocalizations.of(context)!.myOrders,
                    onTap: () => navigateTo(context: context, screen: const MyOrdersPage()),
                  ),
                  _divider(context),
                  _customTile(
                    context: context,
                    icon: Icons.favorite_border_rounded,
                    text: AppLocalizations.of(context)!.wishlist,
                    onTap: () => navigateTo(context: context, screen: const FavoritePageMobile()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
          
          Text('Support & Information', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1.0)),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: isDark ? theme.colorScheme.surface : Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: theme.shadowColor.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 15, offset: const Offset(0, 5))],
            ),
            child: Column(
              children: [
                _customTile(
                  context: context,
                  icon: Icons.headset_mic_outlined,
                  text: AppLocalizations.of(context)!.helpCenter,
                  onTap: () => _showHelpCenter(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
          Text('Follow Us', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1.0)),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: isDark ? theme.colorScheme.surface : Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: theme.shadowColor.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 15, offset: const Offset(0, 5))],
            ),
            child: Column(
              children: [
                _customTile(
                  context: context,
                  icon: Icons.camera_alt_outlined,
                  text: 'Instagram',
                  onTap: () async {
                    final uri = Uri.parse('https://www.instagram.com/sadhanacart?igsh=dDl5Z2drcTNxMWVl');
                    if (await canLaunchUrl(uri)) await launchUrl(uri);
                  },
                ),
                _divider(context),
                _customTile(
                  context: context,
                  icon: Icons.facebook_outlined,
                  text: 'Facebook',
                  onTap: () async {
                    final uri = Uri.parse('https://www.facebook.com/profile.php?id=61575347044374');
                    if (await canLaunchUrl(uri)) await launchUrl(uri);
                  },
                ),
                _divider(context),
                _customTile(
                  context: context,
                  icon: Icons.ondemand_video,
                  text: 'YouTube',
                  onTap: () async {
                    final uri = Uri.parse('https://youtube.com/@sadhanacart?si=LISv3Yh-vcCuCKnQ');
                    if (await canLaunchUrl(uri)) await launchUrl(uri);
                  },
                ),
              ],
            ),
          ),

          if (isLoggedIn) ...[
            const SizedBox(height: 32),
            Text('Account Actions', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1.0)),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: isDark ? theme.colorScheme.surface : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: theme.shadowColor.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 15, offset: const Offset(0, 5))],
              ),
              child: Column(
                children: [
                  _customTile(
                    context: context,
                    icon: Icons.logout_rounded,
                    text: AppLocalizations.of(context)!.logout,
                    iconColor: theme.colorScheme.error,
                    textColor: theme.colorScheme.error,
                    onTap: () async {
                      await AuthService.signOut(ref: ref);
                      ref.read(authNotifierProvider.notifier).logout();
                      await ref.read(userRecentlyViewedNotifierProvider.notifier).clear();
                      if (context.mounted) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => const OnboardPageMobile()),
                        );
                      }
                    },
                  ),
                  _divider(context),
                  _customTile(
                    context: context,
                    icon: Icons.person_remove_outlined,
                    text: AppLocalizations.of(context)!.deleteAccount,
                    iconColor: theme.colorScheme.error,
                    textColor: theme.colorScheme.error,
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          backgroundColor: theme.colorScheme.surface,
                          title: Text(AppLocalizations.of(context)!.deleteAccountTitle, style: TextStyle(color: theme.colorScheme.onSurface)),
                          content: Text(
                            'Are you sure you want to delete your account? This action cannot be undone.',
                            style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.85)),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(AppLocalizations.of(context)!.cancel, style: TextStyle(color: theme.colorScheme.onSurface)),
                            ),
                            TextButton(
                              onPressed: () async {
                                Navigator.pop(context);
                                final success = await AuthService.deleteAccount(ref: ref, context: context);
                                if (success && context.mounted) {
                                  showCustomSnackbar(context: context, message: 'Account deleted successfully.', type: ToastType.success);
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(builder: (_) => const OnboardPageMobile()),
                                    (_) => false,
                                  );
                                } else {
                                  showCustomSnackbar(context: context, message: 'Unable to delete account. Please try again.', type: ToastType.error);
                                }
                              },
                              child: Text(AppLocalizations.of(context)!.delete, style: TextStyle(color: theme.colorScheme.error)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ]
        ],
      )
    );
  }

  Widget _divider(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(color: theme.dividerColor, thickness: 1),
    );
  }

  Widget _customTile({
    required BuildContext context,
    required IconData icon,
    required String text,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
  }) {
    final theme = Theme.of(context);
    final ic = iconColor ?? theme.colorScheme.primary;
    final tc = textColor ?? theme.colorScheme.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: ic.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: ic, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: tc,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: theme.colorScheme.onSurface.withOpacity(0.2), size: 16),
          ],
        ),
      ),
    );
  }
}
