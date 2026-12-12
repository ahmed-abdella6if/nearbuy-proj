import 'package:flutter/material.dart';

class OrderDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> order;

  const OrderDetailsScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final items = order['items'] as List;

    return Scaffold(
      appBar: AppBar(title: const Text("Order Details")),
      body: Column(
        children: [
          Text("Total: ${order['total_price']} EGP"),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];

                return ListTile(
                  title: Text(item['name']),
                  subtitle: Text("Qty: ${item['quantity']}"),
                  trailing: Text("${item['price']} EGP"),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}