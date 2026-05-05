import 'dart:developer';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';
import 'package:sadhana_cart/core/auth service/auth_service.dart';
import 'package:sadhana_cart/core/common repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/validation_helper.dart';
import 'package:sadhana_cart/core/service/google_auth_service.dart';
import 'package:sadhana_cart/core/widgets/custom_text_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/rounded_signin_button.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/auth/view/forgot password/view/forgot_password_mobile.dart';
import 'package:sadhana_cart/features/auth/view/otp/otp_login_page.dart';
import 'package:sadhana_cart/features/auth/view/sign up/view/sign_up_mobile.dart';
import 'package:sadhana_cart/features/bottom nav/view/bottom_nav_option.dart';
import 'package:sadhana_cart/features/wallet/service/wallet_coin_service.dart';

class SignInMobile extends ConsumerStatefulWidget {
  final String? initialEmail;

  const SignInMobile({super.key, this.initialEmail});

  @override
  ConsumerState<SignInMobile> createState() => _SignInMobileState();
}

class _SignInMobileState extends ConsumerState<SignInMobile> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  bool _isSigningIn = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null) {
      emailController.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleEmailLogin() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => _isSigningIn = true);

    try {
      final user = await AuthService.signIn(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
        ref: ref,
        context: context,
      );

      if (user == null) return;

      /// ✅ EMAIL VERIFICATION CHECK
      if (!user.emailVerified) {
        await FirebaseAuth.instance.signOut();

        if (context.mounted) {
          showCustomSnackbar(
            context: context,
            message: "Please verify your email before logging in.",
            type: ToastType.error,
          );
        }

        return;
      }

      await ref.read(authNotifierProvider.notifier).login();

      /// ✅ INIT WALLET
      try {
        await WalletCoinService.initWallet(user.uid);
      } catch (e) {
        log('Wallet init failed: $e');
      }

      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const BottomNavOption()),
          (_) => false,
        );
      }
    } catch (e) {
      log("Login error: $e");
    } finally {
      if (mounted) {
        setState(() => _isSigningIn = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return WillPopScope(
      onWillPop: () async {
        // Prevent going back if signing in
        if (_isSigningIn) {
          showCustomSnackbar(
            context: context,
            message: "Please wait while you are signing in",
            type: ToastType.info,
          );
          return false;
        }
        // Allow back navigation
        return true;
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.background,
        body: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: formKey,
                child: AbsorbPointer(
                  absorbing: _isSigningIn,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      const SizedBox(height: 60),
                      Text(
                        "Welcome Back",
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Sign in to continue to your account",
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 40),

                      /// EMAIL
                      CustomTextFormField(
                        controller: emailController,
                        labelText: "Email address",
                        validator: ValidationHelper.emailValidate(),
                      ),

                      const SizedBox(height: 16),

                      /// PASSWORD
                      CustomTextFormField(
                        controller: passwordController,
                        labelText: "Password",
                        validator: ValidationHelper.passwordValidate(
                          number: passwordController.text.length,
                        ),
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),

                      Align(
                        alignment: Alignment.centerRight,
                        child: CustomTextButton(
                          text: "Forgot Password?",
                          onPressed: () {
                            navigateTo(
                              context: context,
                              screen: const ForgotPasswordMobile(),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// EMAIL SIGN IN
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _handleEmailLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: const Text("Sign in with email", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),

                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(child: Divider(color: theme.dividerColor)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text("or", style: TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.5))),
                          ),
                          Expanded(child: Divider(color: theme.dividerColor)),
                        ],
                      ),
                      const SizedBox(height: 24),

                      /// OTP LOGIN
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton.icon(
                          onPressed: () => navigateTo(context: context, screen: const OtpLoginPage()),
                          icon: Icon(Icons.phone_android_rounded, color: theme.colorScheme.primary),
                          label: Text("Login with Phone OTP", style: TextStyle(color: theme.colorScheme.primary, fontSize: 16, fontWeight: FontWeight.bold)),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.3), width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// GOOGLE LOGIN
                      Center(
                        child: RoundedSigninButton(
                          imagePath: AppImages.googleSvg,
                          onTap: () async {
                            setState(() => _isSigningIn = true);

                            try {
                              final isSuccess =
                              await GoogleLoginService.signInWithGoogle(
                                  context: context);

                              if (!isSuccess) return;

                              await ref
                                  .read(authNotifierProvider.notifier)
                                  .login();

                              final uid = FirebaseAuth
                                  .instance.currentUser?.uid;

                              if (uid != null) {
                                await WalletCoinService.initWallet(uid);
                              }

                              if (context.mounted) {
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(builder: (_) => const BottomNavOption()),
                                  (_) => false,
                                );
                              }
                            } finally {
                              if (mounted) {
                                setState(() => _isSigningIn = false);
                              }
                            }
                          },
                        ),
                      ),

                      const SizedBox(height: 24),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("Don't have an account? "),
                          CustomTextButton(
                            text: "Sign Up",
                            onPressed: () {
                              navigateTo(
                                context: context,
                                screen: const SignUpMobile(),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          /// FULL SCREEN LOADER
          if (_isSigningIn)
            Positioned.fill(
              child: Container(
                color: Colors.black54,
                child: Center(
                  child: Lottie.asset(
                    'assets/lottie/circle-loading.json',
                    width: 120,
                    height: 120,
                  ),
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }
}
