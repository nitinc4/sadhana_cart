import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/auth service/auth_service.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common repo/auth/onboard_notifier.dart';
import 'package:sadhana_cart/core/helper/firebase_message_helper.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/features/auth/view/otp/otp_auth_service.dart';
import 'package:sadhana_cart/features/auth/view/otp/new_user_details_page.dart';
import 'package:sadhana_cart/features/auth/view/sign up/view/sign_in_mobile.dart';
import 'package:sadhana_cart/features/auth/view/sign up/view/sign_up_mobile.dart';
import 'package:sadhana_cart/features/bottom nav/view/bottom_nav_option.dart';
import 'package:sadhana_cart/features/profile/view model/user_notifier.dart';
import 'package:sadhana_cart/features/wallet/service/wallet_coin_service.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';

class OtpLoginPage extends ConsumerStatefulWidget {
  const OtpLoginPage({super.key});

  @override
  ConsumerState<OtpLoginPage> createState() => _OtpLoginPageState();
}

class _OtpLoginPageState extends ConsumerState<OtpLoginPage> {
  final phoneController = TextEditingController();
  final otpController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  bool otpSent = false;
  bool loading = false;
  int resendCooldown = 0;

  static const otpLength = 6;

  String get phone => "+91${phoneController.text.trim()}";

  @override
  void dispose() {
    phoneController.dispose();
    otpController.dispose();
    super.dispose();
  }

  Future<void> sendOtp() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => loading = true);

    await OtpAuthService.sendOtp(
      phone: phone,
      onCodeSent: () {
        if (!mounted) return;
        setState(() {
          otpSent = true;
          loading = false;
          resendCooldown = 60;
        });
        startCooldown();
      },
      onError: (e) {
        setState(() => loading = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e)));
      },
    );
  }

  void startCooldown() async {
    while (resendCooldown > 0 && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() => resendCooldown--);
      }
    }
  }

  Future<void> verifyOtp() async {
    if (otpController.text.length != otpLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter 6 digit OTP")),
      );
      return;
    }

    setState(() => loading = true);
    final user = await OtpAuthService.verifyOtp(phone, otpController.text);

    if (user == null) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid OTP")),
      );
      return;
    }

    await checkUser(user);
    setState(() => loading = false);
  }

  Future<void> checkUser(User user) async {
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    final auth = ref.read(authNotifierProvider.notifier);
    ref.read(onboardProvider.notifier).setSeen();

    if (doc.exists) {
      // Start independent tasks in parallel to improve performance
      Future.wait([
        WalletCoinService.initWallet(user.uid),
        FirebaseMessageHelper.createFcmToken().then((token) async {
          if (token != null) {
            await AuthService.userRef.doc(user.uid).update({'fcmToken': token});
          }
        }),
      ]);

      await auth.login();
      ref.invalidate(getCurrentUserProfile);

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const BottomNavOption()),
          (_) => false,
        );
      }
    } else {
      if (mounted) {
        navigateToReplacement(
          context: context,
          screen: NewUserDetailsPage(
            uid: user.uid,
            phone: phoneController.text.trim(),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: otpSent
            ? IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            setState(() {
              otpSent = false;
              otpController.clear();
            });
          },
        )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 60),
                Text(
                  otpSent
                      ? "Verify OTP"
                      : "Login with OTP",
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  otpSent
                      ? "We've sent a 6-digit code to $phone"
                      : "We'll send you a verification code",
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 40),

                if (!otpSent) ...[
                  phoneField(theme),
                  const SizedBox(height: 24),
                  primaryButton(
                    loading: loading,
                    text: "Send OTP",
                    onPressed: sendOtp,
                  ),
                ] else ...[
                  otpField(theme),
                  const SizedBox(height: 16),
                  if (resendCooldown > 0)
                    Text(
                      "Resend in $resendCooldown sec",
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    TextButton(
                      onPressed: sendOtp,
                      child: const Text("Resend OTP"),
                    ),
                  const SizedBox(height: 24),
                  primaryButton(
                    loading: loading,
                    text: "Verify OTP",
                    onPressed: verifyOtp,
                  ),
                ],

                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(child: Divider(color: theme.dividerColor)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text("or continue with", style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5))),
                    ),
                    Expanded(child: Divider(color: theme.dividerColor)),
                  ],
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () => navigateToReplacement(context: context, screen: const SignInMobile()),
                    icon: Icon(Icons.email_outlined, color: theme.colorScheme.primary),
                    label: Text("Login with Email", style: TextStyle(color: theme.colorScheme.primary, fontSize: 16, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.3), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: () => navigateToReplacement(context: context, screen: const SignUpMobile()),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: theme.colorScheme.onSurface.withOpacity(0.3), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text("Create an account", style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.7), fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget phoneField(ThemeData theme) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.brightness == Brightness.dark 
              ? theme.colorScheme.onSurface.withOpacity(0.2) 
              : theme.dividerColor,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Text("🇮🇳 +91", style: TextStyle(fontSize: 16)),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                border: InputBorder.none,
                counterText: "",
                hintText: "Enter mobile number",
              ),
              validator: (v) {
                if (v == null || v.length != 10) {
                  return "Enter valid 10 digit number";
                }
                return null;
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget otpField(ThemeData theme) {
    final borderColor = theme.brightness == Brightness.dark 
        ? theme.colorScheme.onSurface.withOpacity(0.2) 
        : theme.dividerColor;

    final baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: borderColor, width: 1),
    );

    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: theme.colorScheme.primary.withOpacity(0.5),
        width: 1.5,
      ),
    );

    return TextFormField(
      controller: otpController,
      keyboardType: TextInputType.number,
      maxLength: otpLength,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: theme.colorScheme.onSurface,
        fontSize: 18,
        letterSpacing: 8,
      ),
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        counterText: "",
        filled: true,
        fillColor: theme.colorScheme.surface,
        border: baseBorder,
        enabledBorder: baseBorder,
        focusedBorder: focusedBorder,
        hintText: "000000",
        hintStyle: TextStyle(
          color: theme.colorScheme.onSurface.withOpacity(0.4),
          letterSpacing: 8,
        ),
      ),
    );
  }

  Widget primaryButton({
    required bool loading,
    required String text,
    required VoidCallback onPressed,
  }) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: theme.colorScheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: loading
            ? const SizedBox(
          width: 22,
          height: 22,
          child: Loader(size: 18),
        )
            : Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
    );
  }
}
