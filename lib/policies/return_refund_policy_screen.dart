import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/colors/app_color.dart'; // Your app colors

class ReturnRefundPolicyScreen extends StatelessWidget {
  const ReturnRefundPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Return & Refund Policy'),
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
              'RETURN & REFUND POLICY – Sadhana Cart',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 32),

            _PolicySection(
              title: 'Return Period',
              content: 'Products are eligible for return within 5 days from the date of delivery.',
            ),

            _PolicySection(
              title: 'Returns Are Accepted If',
              content: 'Returns will be accepted only if all the following conditions are met:\n\n'
                  '• Product is damaged, defective, or not functioning properly\n'
                  '• Wrong product was delivered\n'
                  '• Product has missing parts or accessories\n'
                  '• All original tags, labels, and barcodes are intact and attached to the product\n'
                  '• Product is unused, unwashed, and in original condition\n'
                  '• Product is returned in its original packaging along with the invoice',
            ),

            _PolicySection(
              title: 'Non-Returnable Items',
              content: 'The following items are not eligible for return or refund:\n\n'
                  '• Perishable goods\n'
                  '• Personal care and hygiene products\n'
                  '• Customized or made-to-order products\n'
                  '• Products marked as "Non-Returnable" at the time of purchase',
            ),

            _PolicySection(
              title: 'Return Process',
              content: '• Return requests must be raised through the app within the return period.\n'
                  '• Products will be inspected after pickup before approval.',
            ),

            _PolicySection(
              title: 'Refund Process',
              content: '• Approved refunds will be processed after successful quality inspection.\n'
                  '• Refunds will be credited to the original payment method.\n'
                  '• Refund processing may take 5–7 business days after approval.',
            ),

            _PolicySection(
              title: 'Exchange Policy',
              content: '• Exchanges are allowed only for eligible products and subject to availability.\n'
                  '• Exchange requests must be raised within the return period.',
            ),

            _PolicySection(
              title: 'Important Notes',
              content: '• Returns without original tags or packaging may be rejected.\n'
                  '• Misuse of the return or refund policy may result in account restrictions.',
              isWarning: true,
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
  final bool isWarning;

  const _PolicySection({
    required this.title,
    required this.content,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isWarning ? const Color(0xFFFFF3CD) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isWarning
            ? Border.all(color: const Color(0xFFFFA500), width: 1)
            : null,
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
            children: [
              if (isWarning)
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFFFA500),
                  size: 22,
                ),
              if (isWarning) const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isWarning ? const Color(0xFFFF8C00) : Colors.black87,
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
