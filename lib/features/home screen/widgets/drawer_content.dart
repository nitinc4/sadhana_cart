import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20model/customer/customer_model.dart';
import 'package:sadhana_cart/core/helper/extension_helper.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/ui_template/catagories/categories_page_mobile.dart';
import 'package:sadhana_cart/features/auth/view/otp/otp_login_page.dart';
import 'package:sadhana_cart/features/auth/view/sign%20up/view/sign_up_mobile.dart';
import 'package:sadhana_cart/features/cart/view/cart_page_mobile.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/settings/view/about_us_page.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/settings/view/faq_page.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/settings/view/privacy_policy_page.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/settings/view/terms_of_use_page.dart';
import 'package:sadhana_cart/features/profile/view/profile_page_mobile.dart';
import 'package:sadhana_cart/features/wallet/view/wallet_page_mobile.dart';
import 'package:sadhana_cart/main.dart';
import 'package:sadhana_cart/core/themes/theme_provider.dart';
import 'package:sadhana_cart/features/order/widgets/my%20orders/view/my_orders_page.dart';
import 'package:sadhana_cart/features/favorites/view/favorite_page_mobile.dart';
import 'package:sadhana_cart/features/profile/widget/address/view/user_address_page.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/settings/view/refer_and_earn_page.dart';
import 'package:sadhana_cart/policies/return_refund_policy_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sadhana_cart/core/common%20services/chat_support/chat_service.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/settings/view/chat_support_page.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/features/notification/view/notification_page_mobile.dart';


import '../../../core/auth service/auth_service.dart';
import '../../profile/widget/payment/view/payment_method.dart';
import 'package:sadhana_cart/features/home screen/view/offers_deals_page.dart';
import 'package:sadhana_cart/features/home screen/view/new_arrivals_page.dart';
import 'package:sadhana_cart/policies/store_policy.dart';


class DrawerContent extends ConsumerWidget {
  final bool isLoggedIn;
  final CustomerModel? user;

  const DrawerContent({
    super.key,
    required this.isLoggedIn,
    this.user,
  });

  Future<void> _showHelpCenter(BuildContext context) async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
        final theme = Theme.of(ctx);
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
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(50),
                ),
              ),
              Row(
                children: [
                  Icon(Icons.headset_mic_rounded, color: theme.colorScheme.primary, size: 24),
                  const SizedBox(width: 8),
                  Text(AppLocalizations.of(context)!.helpCenter,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
                ],
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(AppLocalizations.of(context)!.assistiveWeAreHappy,
                    style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withOpacity(0.8))),
              ),
              const SizedBox(height: 14),
              _helpTile(ctx,
                icon: Icons.call,
                title: AppLocalizations.of(context)!.callUs,
                value: "+91 94488 10877",
                onTap: () async {
                  final uri = Uri(scheme: 'tel', path: '+919448810877');
                  if (await canLaunchUrl(uri)) await launchUrl(uri);
                },
              ),
              _helpTile(ctx,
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
    final theme = Theme.of(context);
    return SafeArea(
      child: Container(
        color: theme.colorScheme.surface,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // FIX 1: Pass 'context' to the function
            isLoggedIn ? _loggedInHeader(context) : _guestHeader(context),

            if (!isLoggedIn) ..._guestMenu(context, ref),
            if (isLoggedIn) ..._loggedInMenu(context, ref),

            ..._socialMenu(context),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ---------------- SOCIAL MENU ----------------
  List<Widget> _socialMenu(BuildContext context) {
    final theme = Theme.of(context);
    return [
      _divider(context),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text('Follow Us', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface.withOpacity(0.5), letterSpacing: 1.0)),
      ),
      _tile(context, Icons.camera_alt_outlined, 'Instagram', onTap: () async {
        final uri = Uri.parse('https://www.instagram.com/sadhanacart?igsh=dDl5Z2drcTNxMWVl');
        if (await canLaunchUrl(uri)) await launchUrl(uri);
      }),
      _tile(context, Icons.facebook_outlined, 'Facebook', onTap: () async {
        final uri = Uri.parse('https://www.facebook.com/profile.php?id=61575347044374');
        if (await canLaunchUrl(uri)) await launchUrl(uri);
      }),
      _tile(context, Icons.ondemand_video, 'YouTube', onTap: () async {
        final uri = Uri.parse('https://youtube.com/@sadhanacart?si=LISv3Yh-vcCuCKnQ');
        if (await canLaunchUrl(uri)) await launchUrl(uri);
      }),
    ];
  }

  // ---------------- LOGGED-IN HEADER ----------------
  // FIX 1: Add 'BuildContext context' as an argument here
  Widget _loggedInHeader(BuildContext context) {
    final theme = Theme.of(context);
    return DrawerHeader(
      decoration: BoxDecoration(color: theme.colorScheme.surface),
      child: Row(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: theme.colorScheme.onSurface.withOpacity(0.12),
            backgroundImage: ExtensionHelper.getImageProvider(
              user?.profileImage ?? "",
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? "",
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? "",
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.75)),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- LOGGED-IN MENU ----------------
  List<Widget> _loggedInMenu(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeNotifierProvider);
    final themeNotifier = ref.read(themeNotifierProvider.notifier);
    return [
      _tile(context,
        Icons.person,
        AppLocalizations.of(context)!.myProfile,
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const ProfilePageMobile()),
          );
        },
      ),
      _tile(context,
        Icons.shopping_bag,
        AppLocalizations.of(context)!.myOrders,
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const MyOrdersPage()),
          );
        },
      ),
      _tile(context,
        Icons.favorite,
        AppLocalizations.of(context)!.wishlist,
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const FavoritePageMobile()),
          );
        },
      ),
      _tile(context,
        Icons.location_on,
        AppLocalizations.of(context)!.savedAddresses,
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const UserAddressPage()),
          );
        },
      ),
      // Saved Payments: simple navigation tile to PaymentMethod
      _tile(context,
        Icons.credit_card,
        AppLocalizations.of(context)!.savedPayments,
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const PaymentMethod()),
          );
        },
      ),
      _tile(context,
        Icons.account_balance_wallet,
        AppLocalizations.of(context)!.walletRewards,
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const WalletPage()),
          );
        },
      ),

      _divider(context),

      _tile(context,
        Icons.notifications,
        AppLocalizations.of(context)!.notificationsLabel,
        onTap: () {
          navigateTo(context: context, screen: const NotificationPageMobile());
        },
      ),
      _tile(context, Icons.card_giftcard, AppLocalizations.of(context)!.referAndEarn, onTap: () {
        navigateTo(context: context, screen: const ReferAndEarnPage());
      }),
      _tile(context, Icons.support_agent, AppLocalizations.of(context)!.customerSupport, onTap: () async {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const Center(child: Loader()),
        );

        try {
          const supportId = 'support';
          final chatId = await ChatService.getOrCreateConversation(supportId);
          if (context.mounted) navigateBack(context: context);
          if (context.mounted) {
            navigateTo(context: context, screen: ChatSupportPage(chatId: chatId));
          }
        } catch (e) {
          if (context.mounted) navigateBack(context: context);
          if (context.mounted) {
            showCustomSnackbar(context: context, message: e.toString(), type: ToastType.error);
          }
        }
      }),

      _tile(context, Icons.question_answer, AppLocalizations.of(context)!.faqs, onTap: () {
        navigateTo(context: context, screen: const FAQPage());
      }),

      _divider(context),

      _tile(context, Icons.language, AppLocalizations.of(context)!.language, onTap: () {
        showDialog(
          context: context,
          builder: (BuildContext context) {
            final dialogTheme = Theme.of(context);
            return AlertDialog(
              backgroundColor: dialogTheme.colorScheme.surface,
              title: Text(AppLocalizations.of(context)!.language, style: TextStyle(color: dialogTheme.colorScheme.onSurface)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    title: Text("English", style: TextStyle(color: dialogTheme.colorScheme.onSurface)), // Keep English as is
                    onTap: () {
                      Navigator.pop(context);
                      // Update the app locale using the localeProvider defined in main.dart
                      ref.read(localeProvider.notifier).state = const Locale('en', '');
                    },
                  ),
                  ListTile(
                    title: Text("Tamil", style: TextStyle(color: dialogTheme.colorScheme.onSurface)),
                    onTap: () {
                      Navigator.pop(context);
                      ref.read(localeProvider.notifier).state = const Locale('ta', '');
                    },
                  ),
                  ListTile(
                    title: Text("Telugu", style: TextStyle(color: dialogTheme.colorScheme.onSurface)),
                    onTap: () {
                      Navigator.pop(context);
                      ref.read(localeProvider.notifier).state = const Locale('te', '');
                    },
                  ),
                  ListTile(
                    title: Text("Malayalam", style: TextStyle(color: dialogTheme.colorScheme.onSurface)),
                    onTap: () {
                      Navigator.pop(context);
                      ref.read(localeProvider.notifier).state = const Locale('ml', '');
                    },
                  ),
                  ListTile(
                    title: Text("Kannada", style: TextStyle(color: dialogTheme.colorScheme.onSurface)),
                    onTap: () {
                      Navigator.pop(context);
                      ref.read(localeProvider.notifier).state = const Locale('kn', '');
                    },
                  ),
                ],
              ),
            );
          },
        );
      }),
      _tile(context, Icons.dark_mode, AppLocalizations.of(context)!.darkMode, trailing: Switch(
          value: isDark,
          onChanged: (value) {
            // Toggle theme using the notifier's toggle method
            themeNotifier.toggle();
          },
        ),
      ),

      _divider(context),

    _tile(
    context,
    Icons.logout,
    AppLocalizations.of(context)!.logout,
    isDestructive: true,
    onTap: () async {
    Navigator.pop(context);
    await AuthService.signOut(ref: ref);
    },
    ),
    ];
  }

  // ---------------- GUEST HEADER ----------------
  Widget _guestHeader(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      color: theme.colorScheme.surface,
      child: Row(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: theme.colorScheme.onSurface.withOpacity(0.12),
            child: Icon(Icons.person, size: 32, color: theme.colorScheme.onSurface),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.welcome,
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        navigatorKey.currentState?.push(
                          MaterialPageRoute(builder: (_) => const OtpLoginPage()),
                        );
                      },
                      child: Text(AppLocalizations.of(context)!.login, style: TextStyle(color: theme.colorScheme.onPrimary)),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        navigatorKey.currentState?.push(
                          MaterialPageRoute(builder: (_) => const SignUpMobile()),
                        );
                      },
                      child: Text(AppLocalizations.of(context)!.signUp, style: TextStyle(color: theme.colorScheme.onSurface)),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  // ---------------- GUEST MENU ----------------
  List<Widget> _guestMenu(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(themeNotifierProvider);
    final themeNotifier = ref.read(themeNotifierProvider.notifier);
    return [
      _tile(context, Icons.category, AppLocalizations.of(context)!.browseCategories, onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const CategoriesPageMobile()),
          );
        },
      ),
      _tile(context, Icons.local_offer, AppLocalizations.of(context)!.offersAndDeals, onTap: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(builder: (_) => const OffersDealsPage()),
        );
      }),
      _tile(context, Icons.new_releases, AppLocalizations.of(context)!.newArrivals, onTap: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(builder: (_) => const NewArrivalsPage()),
        );
      }),
      // Track Order removed per request
      _tile(context, Icons.favorite_border,
        AppLocalizations.of(context)!.wishlist,
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const FavoritePageMobile()),
          );
        },
      ),
      _tile(context, Icons.shopping_cart,
        AppLocalizations.of(context)!.cart,
        onTap: () {
          Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(builder: (_) => const CartPageMobile()),
          );
        },
      ),

      _divider(context),

      _tile(context, Icons.help_outline,
        AppLocalizations.of(context)!.helpAndSupport,
        onTap: () => _showHelpCenter(context),
      ),
      _tile(context, Icons.question_answer, AppLocalizations.of(context)!.faqs, onTap: () {
        navigateTo(context: context, screen: const FAQPage());
      }),
      _tile(context, Icons.call, AppLocalizations.of(context)!.contactUs, onTap: () => _showHelpCenter(context)),

      _divider(context),

      _tile(context, Icons.info, AppLocalizations.of(context)!.aboutUs, onTap: () {
         navigateTo(context: context, screen: const AboutUsPage());
       }),
      _tile(context, Icons.policy, AppLocalizations.of(context)!.storePolicies,onTap: () {
        navigateTo(context: context, screen: const StorePolicyScreen());
      }),
      _tile(context, Icons.privacy_tip, AppLocalizations.of(context)!.privacyPolicy, onTap: () {
        navigateTo(context: context, screen: const PrivacyPolicyPage());
      }),
      _tile(context, Icons.description, AppLocalizations.of(context)!.termsAndConditions, onTap: () {
        navigateTo(context: context, screen: const TermsOfUsePage());
      }),
      _tile(context, Icons.assignment_return, AppLocalizations.of(context)!.returnAndRefund, onTap: () {
        navigateTo(context: context, screen: const ReturnRefundPolicyScreen());
      }),

      _divider(context),

      _tile(context, Icons.dark_mode, AppLocalizations.of(context)!.darkMode, trailing: Switch(
          value: isDark,
          onChanged: (value) {
            // Toggle theme using the notifier's toggle method
            themeNotifier.toggle();
          },
        ),
      ),
    ];
  }

  // ---------------- COMMON TILE ----------------
  Widget _tile(BuildContext context,
      IconData icon,
      String title, {
        VoidCallback? onTap,
        Widget? trailing,
        bool isDestructive = false,
      }) {
    final theme = Theme.of(context);
    final color = isDestructive ? theme.colorScheme.error : theme.colorScheme.onSurface;
    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? theme.colorScheme.error : theme.colorScheme.primary,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: trailing ?? Icon(Icons.chevron_right, size: 18, color: theme.colorScheme.onSurface.withOpacity(0.6)),
      onTap: onTap,
    );
  }

  Widget _divider(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(height: 24, color: theme.dividerColor, thickness: 0.9),
    );
  }
}

// Add a dropdown menu for language selection
class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
     // FIX 2: Ensure 'localeProvider' is imported/defined
     final locale = ref.watch(localeProvider);

    return DropdownButton<Locale>(
      value: locale,
      onChanged: (Locale? newLocale) {
        if (newLocale != null) {
          ref.read(localeProvider.notifier).state = newLocale;
        }
      },
      items: const [
        DropdownMenuItem(
          value: Locale('en', ''),
          child: Text('English'),
        ),
        DropdownMenuItem(
          value: Locale('ta', ''),
          child: Text('Tamil'),
        ),
        DropdownMenuItem(
          value: Locale('te', ''),
          child: Text('Telugu'),
        ),
        DropdownMenuItem(
          value: Locale('ml', ''),
          child: Text('Malayalam'),
        ),
        DropdownMenuItem(
          value: Locale('kn', ''),
          child: Text('Kannada'),
        ),
      ],
    );
  }
}
