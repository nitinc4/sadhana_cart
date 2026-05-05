import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/auth service/auth_service.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/validation_helper.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_form_field.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';

class ForgotPasswordMobile extends ConsumerStatefulWidget {
  const ForgotPasswordMobile({super.key});

  @override
  ConsumerState<ForgotPasswordMobile> createState() =>
      _ForgotPasswordMobileState();
}

class _ForgotPasswordMobileState
    extends ConsumerState<ForgotPasswordMobile> {
  final TextEditingController emailController =
  TextEditingController();

  final GlobalKey<FormState> _formKey =
  GlobalKey<FormState>();

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    /// Validate first
    if (!_formKey.currentState!.validate()) {
      return;
    }

    ref.read(loadingProvider.notifier).state = true;

    try {
      await AuthService.sendPasswordResetEmail(
        emailController.text.trim(),
        context,
      );

      if (mounted) {
        showCustomSnackbar(
          context: context,
          message:
          "Password reset link sent successfully. Please check your email.",
          type: ToastType.success,
        );

        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        showCustomSnackbar(
          context: context,
          message: _handleError(e),
          type: ToastType.error,
        );
      }
    } finally {
      if (mounted) {
        ref.read(loadingProvider.notifier).state = false;
      }
    }
  }

  String _handleError(Object error) {
    final errorMessage = error.toString();

    if (errorMessage.contains("user-not-found")) {
      return "No account found with this email.";
    } else if (errorMessage.contains("invalid-email")) {
      return "Invalid email address.";
    } else {
      return "Something went wrong. Please try again.";
    }
  }

  @override
  Widget build(BuildContext context) {
    final loader = ref.watch(loadingProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      resizeToAvoidBottomInset: true,

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(20),
        child: CustomElevatedButton(
          onPressed: loader ? null : _submit,
          child: loader
              ? const Loader()
              : const Text(
            "Send Reset Link",
            style: customElevatedButtonTextStyle,
          ),
        ),
      ),

      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 40),

                    Text(
                      "Forgot Password",
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 20),

                    Text(
                      "Enter the email associated with your account. "
                          "We’ll send you a secure link to reset your password.",
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(
                        color: theme
                            .colorScheme.onSurface
                            .withOpacity(0.7),
                      ),
                    ),

                    const SizedBox(height: 40),

                    CustomTextFormField(
                      controller: emailController,
                      labelText: "Email address",
                      keyboardType:
                      TextInputType.emailAddress,
                      autofillHints:
                      const [AutofillHints.email],
                      textInputAction:
                      TextInputAction.done,
                      validator:
                      ValidationHelper.emailValidate(),
                      onFieldSubmitted:
                          (_) => _submit(),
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
