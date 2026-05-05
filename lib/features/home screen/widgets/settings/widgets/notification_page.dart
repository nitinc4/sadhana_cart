import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class NotificationPage extends ConsumerWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showNotify = ref.watch(showNotificationProvider);
    final showLockedNotify = ref.watch(showLockedScreennotificationProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          AppLocalizations.of(context)!.notificationsLabel,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            AppLocalizations.of(context)!.notificationsLabel,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Divider(),

          // Show Notifications
          SwitchListTile(
            value: showNotify,
            onChanged: (value) => ref.read(showNotificationProvider.notifier).state = value,
            activeColor: Theme.of(context).colorScheme.primary,
            title: Text(
              'Show Notifications',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: const Text('Allow the app to show push and in-app notifications.'),
          ),

          // Show on Lock Screen
          SwitchListTile(
            value: showLockedNotify,
            onChanged: (value) => ref.read(showLockedScreennotificationProvider.notifier).state = value,
            activeColor: Theme.of(context).colorScheme.primary,
            title: Text(
              'Show on Lock Screen',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: const Text('Show notification content when the device is locked.'),
          ),

          const SizedBox(height: 18),

          // Preview card
          Text(
            'Notification Preview',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                child: Icon(Icons.notifications, color: Theme.of(context).colorScheme.primary),
              ),
              title: const Text('New offer just for you!'),
              subtitle: const Text('Tap to view details about your personalized offer.'),
              onTap: () {
                // Can navigate to a notifications screen or show details
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notification tapped')));
              },
            ),
          ),

          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: () {
              // Quick test action to show how notifications look in-app
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('This is a test notification')),
              );
            },
            icon: const Icon(Icons.send),
            label: const Text('Send Test Notification'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),

          const SizedBox(height: 24),

          // Small help text
          Text(
            'You can control whether the app shows notifications and whether they appear on your lock screen. For system-level notification channels, open your device settings.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
