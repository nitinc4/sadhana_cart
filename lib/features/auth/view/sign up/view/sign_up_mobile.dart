import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/auth%20service/auth_service.dart';
import 'package:sadhana_cart/core/common%20repo/auth/auth_notifier.dart';
import 'package:sadhana_cart/core/common%20repo/auth/onboard_notifier.dart';
import 'package:sadhana_cart/core/constants/app_images.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/helper/validation_helper.dart';
import 'package:sadhana_cart/core/service/google_auth_service.dart';
import 'package:sadhana_cart/core/widgets/custom_text_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/rounded_signin_button.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/core/common services/customer/customer_service.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/features/auth/view/sign%20up/view/sign_in_mobile.dart';
import 'package:sadhana_cart/features/bottom%20nav/view/bottom_nav_option.dart';
import 'package:sadhana_cart/features/profile/view%20model/user_notifier.dart';
import 'package:sadhana_cart/features/auth/view/sign%20up/view/email_otp_verification_page.dart';

class SignUpMobile extends ConsumerStatefulWidget {
  const SignUpMobile({super.key});

  @override
  ConsumerState<SignUpMobile> createState() => _SignUpMobileState();
}

class _SignUpMobileState extends ConsumerState<SignUpMobile> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final referralController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    referralController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final confirmEye = ref.watch(confirmPassEyeProvider);
    final passEye = ref.watch(passEyeProvider);
    final loader = ref.watch(loadingProvider);
    final auth = ref.read(authNotifierProvider.notifier);

    return WillPopScope(
      onWillPop: () async {
        if (loader) {
          showCustomSnackbar(
            context: context,
            message: "Please wait while your account is being created",
            type: ToastType.info,
          );
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: AbsorbPointer(
                absorbing: loader,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 60),
                    Text(
                      "Create Account",
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Sign up to get started",
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 40),
                    CustomTextFormField(
                      controller: nameController,
                      labelText: "Enter your name",
                      validator: ValidationHelper.validateTextField(text: "Name"),
                    ),
                    const SizedBox(height: 16),
                    CustomTextFormField(
                      controller: emailController,
                      labelText: "Email address",
                      validator: ValidationHelper.emailValidate(),
                    ),
                    const SizedBox(height: 16),
                    CustomTextFormField(
                      controller: passwordController,
                      labelText: "Password",
                      obscureText: passEye,
                      suffixIcon: IconButton(
                        onPressed: () => ref.read(passEyeProvider.notifier).state = !passEye,
                        icon: Icon(
                          passEye ? Icons.visibility_off : Icons.visibility,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                      validator: ValidationHelper.passwordValidate(
                        number: passwordController.text.length,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextFormField(
                      controller: confirmPasswordController,
                      labelText: "Confirm password",
                      obscureText: confirmEye,
                      suffixIcon: IconButton(
                        onPressed: () => ref.read(confirmPassEyeProvider.notifier).state = !confirmEye,
                        icon: Icon(
                          confirmEye ? Icons.visibility_off : Icons.visibility,
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                      validator: ValidationHelper.passwordValidate(
                        number: confirmPasswordController.text.length,
                      ),
                    ),
                    const SizedBox(height: 12),
                    CustomTextFormField(
                      controller: referralController,
                      labelText: "Referral code (optional)",
                      validator: (val) => null,
                    ),
                    const SizedBox(height: 30),
                    Center(
                      child: SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;
                            if (passwordController.text.trim() != confirmPasswordController.text.trim()) {
                              if (context.mounted) showCustomSnackbar(context: context, message: 'Passwords do not match', type: ToastType.error);
                              return;
                            }
                            final referral = referralController.text.trim();
                            if (referral.isNotEmpty) {
                              ref.read(loadingProvider.notifier).state = true;
                              final isValid = await CustomerService.isReferralCodeValid(referral);
                              ref.read(loadingProvider.notifier).state = false;
                              if (!isValid) {
                                if (context.mounted) {
                                  final msg = AppLocalizations.of(context)?.invalidReferralCode ?? 'Invalid referral code';
                                  showCustomSnackbar(context: context, message: msg, type: ToastType.error);
                                }
                                return;
                              }
                            }
                            ref.read(loadingProvider.notifier).state = true;
                            final success = await AuthService.createAccount(
                              name: nameController.text.trim(),
                              email: emailController.text.trim(),
                              password: passwordController.text.trim(),
                              ref: ref,
                              context: context,
                            );
                            ref.read(loadingProvider.notifier).state = false;
                            if (success) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => EmailOtpVerificationPage(email: emailController.text.trim()),
                                ),
                              );
                            }
                          },
                          child: loader
                              ? const Loader()
                              : const Text(
                            "Sign Up",
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Text(
                        "or continue with",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ),
                    Center(
                      child: RoundedSigninButton(
                        imagePath: AppImages.googleSvg,
                        onTap: () async {
                          final isSuccess = await GoogleLoginService.signInWithGoogle(context: context);
                          if (!isSuccess) return;
                          ref.read(onboardProvider.notifier).setSeen();
                          await auth.login();
                          ref.invalidate(getCurrentUserProfile);
                          if (context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (_) => const BottomNavOption()),
                              (_) => false,
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Already have an account? ",
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onBackground,
                          ),
                        ),
                        CustomTextButton(
                          text: "Sign In",
                          onPressed: () {
                            navigateTo(
                              context: context,
                              screen: const SignInMobile(),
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
      ),
    );
  }
}
