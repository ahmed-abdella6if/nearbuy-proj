import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aha/pages/offers_screen.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  static const routeName = '/orders';

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("My Orders"),
        backgroundColor: const Color(0xFF2E7D32),
      ),

      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: Supabase.instance.client
            .from('orders')
            .stream(primaryKey: ['id'])
            .eq('user_id', user!.id)
            .order('created_at', ascending: false),

        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final orders = snapshot.data!;

          if (orders.isEmpty) {
            return const Center(
              child: Text(
                "No orders yet",
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),

            itemCount: orders.length,

            itemBuilder: (context, i) {

              final order = orders[i];

              final selected =
                  order['final_status'] == 'selected';

              return Card(
                elevation: 3,

                margin: const EdgeInsets.only(bottom: 14),

                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),

                child: Padding(
                  padding: const EdgeInsets.all(14),

                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,

                    children: [

                      // =====================
                      // ORDER ID
                      // =====================
                      Text(
                        "Order #${order['id'].toString().substring(0, 8)}",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      // =====================
                      // STATUS
                      // =====================
                      Row(
                        children: [

                          const Text(
                            "Status: ",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          Text(
                            order['final_status'] ?? 'pending',

                            style: TextStyle(
                              color: selected
                                  ? const Color(0xFF2E7D32)
                                  : Colors.orange,

                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),

                      // =====================
                      // TOTAL
                      // =====================
                      Text(
                        "Total: ${order['total_price']} EGP",
                      ),

                      const SizedBox(height: 6),

                      // =====================
                      // ITEMS
                      // =====================
                      if (order['item_names'] != null)
                        Text(
                          "Items: ${order['item_names']}",
                        ),

                      const SizedBox(height: 14),

                      // =====================
                      // VIEW OFFERS BUTTON
                      // =====================
                      SizedBox(
                        width: double.infinity,

                        child: ElevatedButton(
                          style:
                          ElevatedButton.styleFrom(
                            backgroundColor:
                            const Color(0xFF2E7D32),
                          ),

                          onPressed: () {

                            Navigator.push(
                              context,

                              MaterialPageRoute(
                                builder: (_) =>
                                    OffersScreen(
                                      orderId:
                                      order['id'],
                                    ),
                              ),
                            );
                          },

                          child: const Text(
                            "View Offers",
                            style: TextStyle(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}