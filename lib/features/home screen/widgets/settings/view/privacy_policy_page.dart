import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/colors/app_color.dart'; // Your app colors

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: AppColor.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PRIVACY POLICY – Sadhana Cart',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Sadhana Cart respects your privacy and is committed to protecting your personal data.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.black54,
                fontStyle: FontStyle.italic,
              ),
            ),
            SizedBox(height: 32),

            _PolicySection(
              title: 'Information We Collect',
              content: 'We may collect:\n\n'
                  '• Name, phone number, email address\n'
                  '• Shipping and billing address\n'
                  '• Order and payment details\n'
                  '• Device and app usage data',
            ),

            _PolicySection(
              title: 'How We Use Your Information',
              content: '• To process orders and payments\n'
                  '• To deliver products\n'
                  '• To improve app performance\n'
                  '• To provide customer support\n'
                  '• To send important notifications',
            ),

            _PolicySection(
              title: 'Data Protection',
              content: '• Your data is stored securely\n'
                  '• We do not sell or share your personal data with third parties except for order processing and legal requirements',
            ),

            _PolicySection(
              title: 'Cookies & Tracking',
              content: 'We may use cookies to improve your app experience and personalize content.',
            ),

            _PolicySection(
              title: 'User Rights',
              content: 'You can request access, correction, or deletion of your data anytime by contacting support.',
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final String title;
  final String content;

  const _PolicySection({
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: const TextStyle(
              fontSize: 16,
              height: 1.6,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
