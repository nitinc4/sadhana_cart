import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/colors/app_color.dart'; // Assuming your app colors

class StorePolicyScreen extends StatelessWidget {
  const StorePolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Policies'),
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
              'STORE POLICIES – Sadhana Cart',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 24),
            _PolicySection(
              number: '1.',
              title: 'About Sadhana Cart',
              content: 'Sadhana Cart is an online marketplace that enables users to discover and purchase products through a secure and user-friendly platform.',
            ),
            _PolicySection(
              number: '2.',
              title: 'User Accounts',
              content: 'Users must create an account to place orders or list products.\n\nAll information provided during registration must be accurate and up to date.\n\nUsers are responsible for maintaining the confidentiality of their account credentials.',
            ),
            _PolicySection(
              number: '3.',
              title: 'Product Listings',
              content: 'All products listed on the platform must be legal, genuine, and accurately described.\n\nMisleading or false listings may be removed without prior notice.',
            ),
            _PolicySection(
              number: '4.',
              title: 'Orders & Payments',
              content: 'Orders are confirmed only after successful payment.\n\nWe use secure third-party payment gateways to process transactions.\n\nPrices, offers, and availability may change at any time without prior notice.',
            ),
            _PolicySection(
              number: '5.',
              title: 'Shipping & Delivery',
              content: 'Delivery timelines vary based on vendor, location, and logistics partners.\n\nSadhana Cart is not responsible for delays caused by external delivery services.',
            ),
            _PolicySection(
              number: '6.',
              title: 'Cancellations',
              content: 'Order cancellation is allowed only before shipment, subject to vendor policies.\n\nOnce shipped, cancellation requests may not be accepted.',
            ),
            _PolicySection(
              number: '7.',
              title: 'Platform Usage',
              content: 'Users must use the platform in a lawful and responsible manner.\n\nAny misuse of the platform may result in account suspension or restriction.',
            ),
            _PolicySection(
              number: '8.',
              title: 'Policy Updates',
              content: 'Sadhana Cart reserves the right to modify store policies at any time.\n\nContinued use of the app implies acceptance of updated policies.',
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final String number;
  final String title;
  final String content;

  const _PolicySection({
    required this.number,
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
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
          const SizedBox(height: 4),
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
