import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common%20repo/order/order_notifier.dart';
import 'package:sadhana_cart/core/enums/order_status_enums.dart';
import 'package:sadhana_cart/core/widgets/custom_order_status_button.dart';
import 'package:sadhana_cart/features/order/widgets/my orders/view/custom_orders_list_tile.dart';

class MyOrdersPage extends ConsumerStatefulWidget {
  const MyOrdersPage({super.key});

  @override
  ConsumerState<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends ConsumerState<MyOrdersPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          "My Orders",
          style: TextStyle(
            color: Color.fromARGB(255, 247, 246, 246),
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh orders',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // Force refetch of orders
              ref.read(orderProvider.notifier).fetchCustomOrderDetails();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          SizedBox(
            height: 60,
            width: double.infinity,
            child: ListView.builder(
              itemCount: OrderStatusEnums.values.length,
              scrollDirection: Axis.horizontal,
              physics: const AlwaysScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                return CustomOrderStatusButton(index: index);
              },
            ),
          ),
          const SizedBox(height: 10),
          const Expanded(
            child: CustomOrdersListTile(), // builds each order row
          ),
        ],
      ),
    );
  }
}
