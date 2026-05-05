import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/common%20services/chat_support/chat_service.dart';
import 'package:sadhana_cart/features/home%20screen/widgets/settings/view/chat_support_page.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class SupportPage extends ConsumerStatefulWidget {
  const SupportPage({super.key});

  @override
  ConsumerState<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends ConsumerState<SupportPage> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openChatSupport());
  }

  Future<void> _openChatSupport() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: Loader()),
    );

    try {
      const supportId = 'support';
      final chatId = await ChatService.getOrCreateConversation(supportId);
      if (context.mounted) navigateBack(context: context);
      if (context.mounted) {
        navigateTo(context: context, screen: ChatSupportPage(chatId: chatId));
      }
    } catch (e) {
      if (context.mounted) navigateBack(context: context);
      if (context.mounted) {
        showCustomSnackbar(context: context, message: e.toString(), type: ToastType.error);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.customerSupportTitle),
        backgroundColor: AppColor.primaryColor,
      ),
      body: Center(
        child: _loading
            ? const Loader()
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(AppLocalizations.of(context)!.unableToOpenChat),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _openChatSupport,
                    style: ElevatedButton.styleFrom(backgroundColor: AppColor.primaryColor),
                    child: Text(AppLocalizations.of(context)!.openSupportChat),
                  )
                ],
              ),
      ),
    );
  }
}
