import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/common model/order/order_model.dart';

/// =======================
/// PROVIDER
/// =======================
final trackOrderProvider =
FutureProvider.family<Map<String, dynamic>, String>((ref, shipmentId) async {
  final callable = FirebaseFunctions.instance.httpsCallable('trackOrder');
  final res = await callable.call({'shipmentId': shipmentId});
  return Map<String, dynamic>.from(res.data);
});

/// =======================
/// PAGE
/// =======================
class OrderTrackingPage extends ConsumerWidget {
  final OrderModel order;

  const OrderTrackingPage({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final shipmentIdStr = order.shipmentId.toString();
    final trackingAsync = ref.watch(trackOrderProvider(shipmentIdStr));

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: const Text(
          "Track order",
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
        ),
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // ignore: unused_result
              ref.refresh(trackOrderProvider(shipmentIdStr));
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(height: 0.5, color: cs.outlineVariant),
        ),
      ),
      body: trackingAsync.when(
        loading: () => const _LoadingView(),
        error: (e, _) => _ErrorView(
          message: e.toString(),
          onRetry: () => ref.refresh(trackOrderProvider(shipmentIdStr)),
        ),
        data: (data) => _TrackingView(order: order, data: data),
      ),
    );
  }
}

/// =======================
/// TRACKING VIEW
/// =======================
class _TrackingView extends StatelessWidget {
  final OrderModel order;
  final Map<String, dynamic> data;

  const _TrackingView({required this.order, required this.data});

  @override
  Widget build(BuildContext context) {
    final tracking = data['tracking_data'];
    final shipment = tracking?['shipment_track']?[0];
    final activities =
        tracking?['shipment_track_activities'] as List<dynamic>? ?? [];

    if (shipment == null) {
      return const _WaitingView();
    }

    final status = shipment['current_status'] ?? "Order Placed";
    final awb = shipment['awb_code'] ?? "--";
    final etd = tracking['etd'];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
      child: Column(
        children: [
          _StatusCard(
            orderId: order.shiprocketOrderId.toString(),
            status: status,
            awb: awb,
            eta: etd,
          ),
          const SizedBox(height: 10),
          _ProgressStepper(status: status),
          const SizedBox(height: 10),
          _HistoryCard(activities: activities),
        ],
      ),
    );
  }
}

/// =======================
/// STATUS CARD
/// =======================
class _StatusCard extends StatelessWidget {
  final String orderId;
  final String status;
  final String awb;
  final String? eta;

  const _StatusCard({
    required this.orderId,
    required this.status,
    required this.awb,
    required this.eta,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.local_shipping,
                    color: cs.primary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    status,
                    style: TextStyle(
                      color: cs.primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  "Order #$orderId",
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (eta != null)
              Text(
                "Delivery by ${_formatDate(eta!)}",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurface,
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                _pill(context, "AWB: $awb"),
                const SizedBox(width: 8),
                if (eta != null)
                  _pill(context, "ETA: ${_formatDate(eta!)}"),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: cs.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          color: cs.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// =======================
/// STEPPER
/// =======================
class _ProgressStepper extends StatelessWidget {
  final String status;

  const _ProgressStepper({required this.status});

  int _currentStep() {
    final s = status.toUpperCase();
    if (s.contains("DELIVERED")) return 4;
    if (s.contains("OUT")) return 3;
    if (s.contains("TRANSIT")) return 2;
    if (s.contains("SHIP") || s.contains("PICK")) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final steps = [
      "Confirmed",
      "Shipped",
      "In transit",
      "Out for delivery",
      "Delivered",
    ];
    final current = _currentStep();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Delivery progress",
              style:
              TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Column(
              children: List.generate(steps.length, (i) {
                final active = i <= current;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Icon(
                          active
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 20,
                          color:
                          active ? cs.primary : cs.outline,
                        ),
                        if (i != steps.length - 1)
                          Container(
                            width: 2,
                            height: 26,
                            color: i < current
                                ? cs.primary
                                : cs.outlineVariant,
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          steps[i],
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: i == current
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

/// =======================
/// HISTORY
/// =======================
class _HistoryCard extends StatelessWidget {
  final List activities;

  const _HistoryCard({required this.activities});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    if (activities.isEmpty) return const SizedBox.shrink();

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Tracking history",
              style:
              TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            const SizedBox(height: 8),
            ...activities.map((a) {
              final activity = a['activity'] ?? '';
              final location = a['location'] ?? '';
              final dateStr = a['date'] ?? '';

              return Column(
                children: [
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.location_on,
                        color: cs.primary, size: 20),
                    title: Text(
                      activity,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500),
                    ),
                    subtitle: Text(
                      "${location.isNotEmpty ? '$location\n' : ''}"
                          "${dateStr.isNotEmpty ? _formatDate(dateStr) : ''}",
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (activities.last != a)
                    Divider(color: cs.outlineVariant),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// =======================
/// STATES
/// =======================
class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Loader());
  }
}

class _WaitingView extends StatelessWidget {
  const _WaitingView();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.schedule,
              size: 80, color: cs.primary),
          const SizedBox(height: 12),
          const Text(
            "Tracking will be available soon",
            style:
            TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            "We are waiting for the courier partner to share the first update.",
            style: TextStyle(
              fontSize: 12,
              color: cs.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline,
                size: 70, color: cs.error),
            const SizedBox(height: 12),
            const Text(
              "Unable to load tracking",
              style:
              TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
              ),
              onPressed: onRetry,
              child: const Text("Retry"),
            ),
          ],
        ),
      ),
    );
  }
}

/// =======================
/// HELPERS
/// =======================
String _formatDate(String date) {
  try {
    return DateFormat('dd MMM yyyy, hh:mm a')
        .format(DateTime.parse(date));
  } catch (_) {
    return date;
  }
}
