import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/main.dart';
import 'package:sadhana_cart/features/profile/widget/additional_info_card.dart';
import 'package:sadhana_cart/features/profile/widget/profile_card.dart';
import 'package:sadhana_cart/features/home%20screen/model/custom_home_page_drawer.dart';
import 'package:sadhana_cart/core/themes/app_themes.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class ProfilePageMobile extends ConsumerWidget {
  const ProfilePageMobile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch global locale provider so the page rebuilds on language change
    ref.watch(localeProvider);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      drawer: const CustomHomePageDrawer(),
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.myProfile, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24, color: theme.colorScheme.onSurface, letterSpacing: -0.5)),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: AppThemes.getBackgroundGradient(context),
        child: const SafeArea(
        child: SingleChildScrollView(
          physics: BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 10),
              ProfileCard(),
              SizedBox(height: 30),
              AdditionalInfoCard(),
              SizedBox(height: 40),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
