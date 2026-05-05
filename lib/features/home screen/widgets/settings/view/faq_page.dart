import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';

class FAQPage extends StatelessWidget {
  const FAQPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildGradientAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Frequently Asked Questions (FAQ)',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),

              // Section 1: General Information
              _sectionTitle('1. General Information'),
              _buildQA(
                question: '1. What is this application?',
                answer:
                    'This application is an online shopping platform that allows users to browse products, place orders, make payments, and track deliveries in a simple and secure way.',
              ),
              _buildQA(
                question: '2. Who can use this app?',
                answer: 'Anyone with a valid mobile number or email address can register and use the app.',
              ),
              _buildQA(
                question: '3. Is the app free to use?',
                answer:
                    'Yes, downloading and using the app is completely free. You only pay for the products you purchase.',
              ),

              const SizedBox(height: 8),
              // Section 2: Account & Registration
              _sectionTitle('2. Account & Registration'),
              _buildQA(
                question: '4. Do I need to create an account to use the app?',
                answer:
                    'You can browse products without logging in, but creating an account is required to place orders, track purchases, and access wallet features.',
              ),
              _buildQA(
                question: '5. How do I create an account?',
                answer:
                    'You can sign up using your mobile number or email address by following the registration steps shown in the app.',
              ),
              _buildQA(
                question: '6. I forgot my password. What should I do?',
                answer:
                    'Use the Forgot Password option on the login screen to reset your password securely.',
              ),
              _buildQA(
                question: '7. Can I update my profile information?',
                answer:
                    'Yes. You can edit your profile details such as name, address, and contact information from the Account section.',
              ),

              const SizedBox(height: 8),
              // Section 3: Products & Browsing
              _sectionTitle('3. Products & Browsing'),
              _buildQA(
                question: '8. How can I search for products?',
                answer:
                    'You can search using the search bar or browse products by categories.',
              ),
              _buildQA(
                question: '9. Are all products genuine?',
                answer:
                    'Yes. We ensure that all listed products meet quality standards and are sourced from trusted sellers.',
              ),
              _buildQA(
                question: '10. Will product prices change?',
                answer:
                    'Product prices may change based on availability, offers, or promotions.',
              ),

              const SizedBox(height: 8),
              // Section 4: Cart & Orders
              _sectionTitle('4. Cart & Orders'),
              _buildQA(
                question: '11. How do I add products to the cart?',
                answer: 'Select the product and tap on the Add to Cart button.',
              ),
              _buildQA(
                question: '12. Can I modify my cart?',
                answer:
                    'Yes. You can increase, decrease, or remove items from your cart before placing the order.',
              ),
              _buildQA(
                question: '13. How do I place an order?',
                answer:
                    'Go to the cart, review your items, select a delivery address, choose a payment method, and confirm your order.',
              ),
              _buildQA(
                question: '14. Can I cancel my order?',
                answer:
                    'Order cancellation depends on the order status. Eligible orders can be cancelled from the My Orders section.',
              ),
              _buildQA(
                question: '15. How do I track my order?',
                answer:
                    'Once the order is placed, you can track its status in the Orders section.',
              ),

              const SizedBox(height: 8),
              // Section 5: Payments
              _sectionTitle('5. Payments'),
              _buildQA(
                question: '16. What payment methods are available?',
                answer:
                    'We support online payments, UPI, debit/credit cards, and Cash on Delivery (if available).',
              ),
              _buildQA(
                question: '17. Is online payment safe?',
                answer:
                    'Yes. All payments are processed through secure and trusted payment gateways.',
              ),
              _buildQA(
                question: '18. What happens if my payment fails?',
                answer:
                    'If the payment fails, you can retry or choose another payment method. Any debited amount will be refunded as per policy.',
              ),

              const SizedBox(height: 8),
              // Section 6: Wallet
              _sectionTitle('6. Wallet'),
              _buildQA(
                question: '19. What is the in-app wallet?',
                answer:
                    'The wallet allows you to store refunds, cashback, or reward credits for future purchases.',
              ),
              _buildQA(
                question: '20. How do I use wallet balance?',
                answer:
                    'Wallet balance can be applied automatically during checkout if available.',
              ),
              _buildQA(
                question: '21. Can I withdraw wallet money?',
                answer:
                    'Wallet balance can only be used for purchases within the app and cannot be withdrawn.',
              ),

              const SizedBox(height: 8),
              // Section 7: Refunds & Returns
              _sectionTitle('7. Refunds & Returns'),
              _buildQA(
                question: '22. How do refunds work?',
                answer:
                    'Refunds are processed back to the original payment method or wallet, depending on the order and payment type.',
              ),
              _buildQA(
                question: '23. How long does it take to receive a refund?',
                answer: 'Refunds usually take 5–7 working days to reflect.',
              ),
              _buildQA(
                question: '24. Can I return a product?',
                answer: 'Returns are subject to the return policy mentioned on the product page.',
              ),

              const SizedBox(height: 8),
              // Section 8: Delivery
              _sectionTitle('8. Delivery'),
              _buildQA(
                question: '25. How long does delivery take?',
                answer: 'Delivery timelines vary depending on location and product availability.',
              ),
              _buildQA(
                question: '26. Can I change my delivery address?',
                answer:
                    'You can change the delivery address before placing the order. Changes after placing an order may not be possible.',
              ),

              const SizedBox(height: 8),
              // Section 9: Notifications & Settings
              _sectionTitle('9. Notifications & Settings'),
              _buildQA(
                question: '27. Will I receive order updates?',
                answer:
                    'Yes. You will receive notifications about order status, payments, and offers.',
              ),
              _buildQA(
                question: '28. Does the app support dark mode?',
                answer:
                    'Dark mode support will be available in an upcoming update.',
              ),
              _buildQA(
                question: '29. Is multi-language support available?',
                answer:
                    'Multi-language support will be introduced soon.',
              ),

              const SizedBox(height: 8),
              // Section 10: Security & Privacy
              _sectionTitle('10. Security & Privacy'),
              _buildQA(
                question: '30. Is my data secure?',
                answer:
                    'Yes. We follow strict security standards to protect your personal and payment information.',
              ),
              _buildQA(
                question: '31. Will my information be shared?',
                answer:
                    'Your information will never be shared with third parties without your consent.',
              ),

              const SizedBox(height: 8),
              // Section 11: Support & Help
              _sectionTitle('11. Support & Help'),
              _buildQA(
                question: '32. How do I contact customer support?',
                answer:
                    'You can reach us through the Help & Support section inside the app.',
              ),
              _buildQA(
                question: '33. What should I do if the app crashes?',
                answer:
                    'Please restart the app and ensure you are using the latest version. If the issue continues, contact support.',
              ),

              const SizedBox(height: 8),
              // Section 12: Future Updates
              _sectionTitle('12. Future Updates'),
              _buildQA(
                question: '34. Will new features be added?',
                answer:
                    'Yes. We regularly release updates to improve performance and add new features.',
              ),

              const SizedBox(height: 36),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildGradientAppBar() {
    return AppBar(
      title: const Text(
        'FAQs',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      centerTitle: true,
      elevation: 0,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColor.primaryColor, AppColor.primaryColor.withOpacity(0.8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  Widget _sectionTitle(String title) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );

  Widget _buildQA({required String question, required String answer}) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Text(
          question,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              answer,
              style: const TextStyle(fontSize: 14, height: 1.5, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

