import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutUsPage extends StatelessWidget {
  const AboutUsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: _buildGradientAppBar(),
      body: SafeArea(  // Prevents status bar overlap
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 20, left: 20, right: 20),  // Fixed top padding
          child: Column(
            children: [
              _neumorphicCard(
                icon: Icons.flag_rounded,
                title: "Our Mission",
                content: "To empower small businesses and independent sellers by providing them with the tools and exposure they need to grow online.",
              ),
              const SizedBox(height: 16),
              _neumorphicCard(
                icon: Icons.visibility,
                title: "Our Vision",
                content: "To become the most trusted and user-friendly platform for small business owners and independent sellers.",
              ),
              const SizedBox(height: 16),
              _neumorphicCard(
                icon: Icons.favorite,
                title: "Our Values",
                content: "Integrity, reliability, and customer-first approach. We value small businesses and their growth.",
              ),
              const SizedBox(height: 24),
              _helpCenterSection(context),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildGradientAppBar() {
    return AppBar(
      title: const Text(
        "About Us",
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

  Widget _neumorphicCard({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            offset: const Offset(-8, -8),
            blurRadius: 20,
          ),
          BoxShadow(
            color: Colors.grey.shade300,
            offset: const Offset(8, 8),
            blurRadius: 20,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {}, // Add ripple effect
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.shade200,
                        offset: const Offset(-4, -4),
                        blurRadius: 12,
                      ),
                      BoxShadow(
                        color: Colors.grey.shade300,
                        offset: const Offset(4, 4),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 32, color: AppColor.primaryColor),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        content,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _helpCenterSection(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            offset: const Offset(-6, -6),
            blurRadius: 20,
          ),
          BoxShadow(
            color: Colors.grey.shade300,
            offset: const Offset(6, 6),
            blurRadius: 20,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColor.primaryColor.withOpacity(0.1),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(
              children: [
                Icon(Icons.support_agent_rounded, color: AppColor.primaryColor, size: 28),
                const SizedBox(width: 12),
                const Text(
                  "We're Here to Help",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          _buildHelpTile(context, Icons.call_rounded, "Call Us", "+91 94488 10877",
              () => _launchUri(Uri(scheme: 'tel', path: '+919448810877'))),
          _buildDivider(),
          _buildHelpTile(context, Icons.mail_rounded, "Email Us", "support@sadhanacart.com",
              () => _launchUri(Uri(scheme: 'mailto', path: 'support@sadhanacart.com', query: 'subject=Sadhana%20Cart%20Support'))),
          _buildDivider(),
          _buildHelpTile(context, Icons.access_time_rounded, "Hours", "Mon-Sat • 9AM-6PM", null),
        ],
      ),
    );
  }

  Widget _buildHelpTile(BuildContext context, IconData icon, String title, String subtitle, VoidCallback? onTap) {
    final bool hasAction = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.grey.shade200, offset: const Offset(-4, -4), blurRadius: 12),
                  BoxShadow(color: Colors.grey.shade300, offset: const Offset(4, 4), blurRadius: 12),
                ],
              ),
              child: Icon(icon, color: AppColor.primaryColor, size: 24),
            ),
            const SizedBox(width: 16),  // ✅ Fixed: SizedSize → SizedBox
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  Text(subtitle, style: TextStyle(color: Colors.grey[600], fontSize: 15)),
                ],
              ),
            ),
            if (hasAction) Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey[500], size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() => Divider(height: 1, color: Colors.grey[300], indent: 60, endIndent: 20);

  Future<void> _launchUri(Uri uri) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}
