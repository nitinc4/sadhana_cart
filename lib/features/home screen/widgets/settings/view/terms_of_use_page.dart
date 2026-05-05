import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/colors/app_color.dart'; // Your app colors

class TermsOfUsePage extends StatelessWidget {
  const TermsOfUsePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Terms & Conditions'),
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
              'TERMS & CONDITIONS – Sadhana Cart',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'By accessing or using the Sadhana Cart application, you agree to comply with the following terms and conditions.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.black54,
                fontStyle: FontStyle.italic,
              ),
            ),
            SizedBox(height: 32),

            _TermsSection(
              number: '1.',
              title: 'User Account',
              content: 'Users must create an account to browse, place orders, or access app features.\n\n'
                  'You are responsible for maintaining the confidentiality of your login details.\n\n'
                  'Any activity performed through your account is your responsibility.',
            ),

            _TermsSection(
              number: '2.',
              title: 'Use of the Application',
              content: 'The app must be used only for lawful and personal shopping purposes.\n\n'
                  'Users must not misuse the platform or attempt unauthorized access.\n\n'
                  'Automated tools or scripts to extract data or disrupt services are strictly prohibited.',
            ),

            _TermsSection(
              number: '3.',
              title: 'Product Information',
              content: 'Product details, images, prices, and availability are displayed for user convenience.\n\n'
                  'While we strive for accuracy, errors or updates may occur without prior notice.\n\n'
                  'Product availability may change at any time.',
            ),

            _TermsSection(
              number: '4.',
              title: 'Orders & Payments',
              content: 'Orders are confirmed only after successful payment.\n\n'
                  'Payments are processed through secure third-party payment gateways.\n\n'
                  'Prices, offers, and discounts may be modified without prior notice.',
            ),

            _TermsSection(
              number: '5.',
              title: 'Cancellations & Returns',
              content: 'Order cancellation is allowed only before shipment, subject to eligibility.\n\n'
                  'Returns and refunds are governed by our Return & Refund Policy.\n\n'
                  'Misuse of return or refund facilities may result in restrictions.',
            ),

            _TermsSection(
              number: '6.',
              title: 'Account Suspension or Termination',
              content: 'We reserve the right to suspend or terminate user accounts in case of misuse, fraud, or policy violations.\n\n'
                  'Users may lose access to account data in case of termination.',
            ),

            _TermsSection(
              number: '7.',
              title: 'Intellectual Property',
              content: 'All app content, logos, designs, and software belong to Sadhana Cart.\n\n'
                  'Users may not copy, distribute, or reproduce any content without written permission.',
            ),

            _TermsSection(
              number: '8.',
              title: 'Limitation of Liability',
              content: 'Sadhana Cart provides the platform on an "as is" basis.\n\n'
                  'We are not responsible for losses arising from technical issues, service interruptions, or order delays beyond our control.',
            ),

            _TermsSection(
              number: '9.',
              title: 'Policy Updates',
              content: 'Terms and conditions may be updated at any time.\n\n'
                  'Continued use of the app indicates acceptance of the revised terms.',
            ),

            _TermsSection(
              number: '10.',
              title: 'Contact & Support',
              content: 'For any questions or concerns, users can reach out through the in-app support system.',
            ),
          ],
        ),
      ),
    );
  }
}

class _TermsSection extends StatelessWidget {
  final String number;
  final String title;
  final String content;

  const _TermsSection({
    required this.number,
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                number,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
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
