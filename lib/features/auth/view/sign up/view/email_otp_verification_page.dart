import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/auth/view/sign%20up/view/sign_in_mobile.dart';

class EmailOtpVerificationPage extends ConsumerStatefulWidget {
  final String email;

  const EmailOtpVerificationPage({super.key, required this.email});

  @override
  ConsumerState<EmailOtpVerificationPage> createState() => _EmailOtpVerificationPageState();
}

class _EmailOtpVerificationPageState extends ConsumerState<EmailOtpVerificationPage> {
  final otpController = TextEditingController();
  bool loading = false;
  bool sendingOtp = false;

  @override
  void initState() {
    super.initState();
    // Automatically send OTP when page opens
    sendOtp();
  }

  Future<void> sendOtp() async {
    setState(() => sendingOtp = true);
    try {
      final callable = FirebaseFunctions.instanceFor(region: 'us-central1').httpsCallable('sendEmailOtp');
      await callable.call({'email': widget.email});
      if (mounted) {
        showCustomSnackbar(context: context, message: "OTP sent to ${widget.email}", type: ToastType.success);
      }
    } catch (e) {
      if (mounted) {
        showCustomSnackbar(context: context, message: "Failed to send OTP: $e", type: ToastType.error);
      }
    } finally {
      if (mounted) setState(() => sendingOtp = false);
    }
  }

  Future<void> verifyOtp() async {
    if (otpController.text.length != 6) {
      showCustomSnackbar(context: context, message: "Enter 6-digit OTP", type: ToastType.info);
      return;
    }

    setState(() => loading = true);
    try {
      final callable = FirebaseFunctions.instanceFor(region: 'us-central1').httpsCallable('verifyEmailOtp');
      final result = await callable.call({
        'email': widget.email,
        'otp': otpController.text.trim(),
      });

      if (result.data['success'] == true) {
        if (mounted) {
          showCustomSnackbar(context: context, message: "Email verified! You can now sign in.", type: ToastType.success);
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => SignInMobile(initialEmail: widget.email)),
            (_) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showCustomSnackbar(context: context, message: "Verification failed: $e", type: ToastType.error);
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text("Email Verification")),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              Text(
                "Verify your email",
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                "We've sent a 6-digit code to\n${widget.email}",
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 40),
              TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  hintText: "000000",
                  counterText: "",
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 32),
              CustomElevatedButton(
                onPressed: loading ? null : verifyOtp,
                child: loading ? const Loader() : const Text("Verify & Continue"),
              ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: sendingOtp ? null : sendOtp,
                child: sendingOtp 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text("Resend Code"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
