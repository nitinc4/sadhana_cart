import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_text_button.dart';
import 'package:sadhana_cart/features/auth/view/sign up/view/sign_in_mobile.dart';


class EmailVerificationSentScreen extends ConsumerWidget {
  final String email;
  const EmailVerificationSentScreen({super.key, required this.email});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Verify your email')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'A verification email has been sent to',
              style: theme.textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(email, style: theme.textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            const Text(
              'Please open the email and click the verification link. After verification, come back and sign in.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            CustomElevatedButton(
              child: const Text('I have verified'),
              onPressed: () async {
                // Attempt to sign in will be done on sign-in page; just navigate to sign-in
                if (context.mounted) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const SignInMobile()),
                  );
                }
              },
            ),
            const SizedBox(height: 12),
            CustomTextButton(
              text: 'Resend verification email',
              onPressed: () async {
                // Resend email by trying to sign-in briefly then send verification, or use Firebase action
                // We'll ask user to sign-in to resend; navigate to sign in with email prefilled
                if (context.mounted) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SignInMobile(initialEmail: email),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
