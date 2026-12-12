import 'package:flutter/material.dart';
import 'package:aha/app_state.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  static const routeName = 'cart_screen';
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  double discount = 0.0;
  final discountController = TextEditingController();

  void applyDiscount(List items) {
    final subtotal = items.fold<double>(
      0,
          (sum, item) =>
      sum +
          (double.parse(item['price'].toString()) *
              (item['quantity'] ?? 1)),
    );

    setState(() {
      discount = subtotal * 0.1;
    });
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(title: const Text("Cart")),
      body: ValueListenableBuilder<List<Map<String, dynamic>>>(
        valueListenable: AppState.cart,
        builder: (context, cart, _) {
          if (cart.isEmpty) {
            return const Center(child: Text("Cart is empty"));
          }

          final subtotal = cart.fold<double>(
            0,
                (sum, item) =>
            sum +
                (double.parse(item['price'].toString()) *
                    (item['quantity'] ?? 1)),
          );

          final total = subtotal - discount;

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: cart.length,
                  itemBuilder: (context, i) {
                    final item = cart[i];

                    return ListTile(
                      leading: Image.network(item['photoUrl'] ?? ''),
                      title: Text(item['name']),
                      subtitle: Text("Qty: ${item['quantity']}"),
                      trailing: Text(
                        "${item['price'] - 2}-${item['price'] + 2} EGP",
                      ),
                    );
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: discountController,
                      decoration: InputDecoration(
                        hintText: "Discount code",
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.check),
                          onPressed: () => applyDiscount(cart),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),


                    Text(
                      "Total: ${(total * 0.9).toStringAsFixed(0)}-${(total * 1.1).toStringAsFixed(0)} EGP",
                    ),                    const SizedBox(height: 10),
                    ElevatedButton(
                      child: const Text("Checkout"),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CheckoutScreen(
                              totalPrice: total,
                              cartItems: cart,
                            ),
                          ),
                        );
                      },
                    )
                  ],
                ),
              )
            ],
          );
        },
      ),
    );
  }
}