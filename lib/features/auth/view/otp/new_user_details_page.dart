import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common services/customer/customer_service.dart';
import 'package:sadhana_cart/core/helper/firebase_message_helper.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/validation_helper.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/bottom nav/view/bottom_nav_option.dart';
import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';
import 'package:sadhana_cart/features/wallet/service/wallet_coin_service.dart';

class NewUserDetailsPage extends ConsumerStatefulWidget {
  final String uid;
  final String phone;

  const NewUserDetailsPage({
    super.key,
    required this.uid,
    required this.phone,
  });

  @override
  ConsumerState<NewUserDetailsPage> createState() => _NewUserDetailsPageState();
}

class _NewUserDetailsPageState extends ConsumerState<NewUserDetailsPage> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final referralController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  bool loading = false;

  static String _generateReferralCode(String name) {
    final prefix = name.length >= 2
        ? name.substring(0, 2).toUpperCase()
        : name.toUpperCase().padRight(2, 'X');
    final r = Random();
    final digits = List.generate(5, (_) => r.nextInt(10).toString()).join();
    return "$prefix$digits";
  }

  int? _phoneAsInt() {
    final s = widget.phone.replaceAll(RegExp(r'\D'), '');
    return int.tryParse(s);
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    referralController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!formKey.currentState!.validate()) return;
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final referral = referralController.text.trim();

    setState(() => loading = true);

    try {
      final referralCode = _generateReferralCode(name);
      final token = await FirebaseMessageHelper.createFcmToken();
      final contactNo = _phoneAsInt();

      final data = <String, dynamic>{
        'customerId': widget.uid,
        'name': name,
        'email': email.isEmpty ? null : email,
        'contactNo': contactNo,
        'referralCode': referralCode,
        'profileImage': '',
        'walletBalance': 0,
        'walletCoins': 0,
        'fcmToken': token,
        'createdAt': DateTime.now().toIso8601String(),
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .set(data, SetOptions(merge: true));

      if (referral.isNotEmpty) {
        final result = await CustomerService.referCustomer(referralCode: referral.trim());
        if (result == ReferralResult.success && mounted) {
          showCustomSnackbar(
            context: context,
            message: "Referral applied successfully!",
            type: ToastType.success,
          );
        }
      }

      await WalletCoinService.initWallet(widget.uid);
      await ref.read(authNotifierProvider.notifier).login();
      ref.invalidate(getCurrentUserProfile);

      if (!mounted) return;
      navigateToReplacement(
        context: context,
        screen: const BottomNavOption(),
      );
    } catch (e) {
      if (mounted) {
        showCustomSnackbar(
          context: context,
          message: "Something went wrong. Please try again.",
          type: ToastType.error,
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: theme.colorScheme.onBackground,
        title: Text(
          "Complete your profile",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onBackground,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: AbsorbPointer(
              absorbing: loading,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Text(
                    "Add your details to continue",
                    style: TextStyle(
                      color: theme.colorScheme.onSurface.withOpacity(0.8),
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 28),
                  CustomTextFormField(
                    controller: nameController,
                    labelText: "Full name",
                    hintText: "Enter your name",
                    validator: ValidationHelper.validateTextField(text: "Name"),
                  ),
                  const SizedBox(height: 16),
                  CustomTextFormField(
                    controller: emailController,
                    labelText: "Email (optional)",
                    hintText: "your@email.com",
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      return ValidationHelper.emailValidate()(v);
                    },
                  ),
                  const SizedBox(height: 16),
                  CustomTextFormField(
                    controller: referralController,
                    labelText: "Referral code (optional)",
                    hintText: "If you have one",
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: CustomElevatedButton(
                      onPressed: _submit,
                      child: loading
                          ? const Loader()
                          : const Text("Continue", style: customElevatedButtonTextStyle),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
