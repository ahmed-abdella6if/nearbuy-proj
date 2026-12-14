import 'package:flutter/material.dart';

import 'package:aha/app_state.dart';
import 'package:aha/utils/ui.dart';
import 'checkout_screen.dart';

/// Discount codes the app accepts, and the share they take off.
const _discountCodes = {'NEARBUY10': 0.10};

class CartScreen extends StatefulWidget {
  static const routeName = 'cart_screen';
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _codeController = TextEditingController();
  String? _appliedCode;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _applyCode() {
    FocusScope.of(context).unfocus();
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      showMessage(context, tr('Enter a discount code first', 'اكتب كود الخصم أولاً'), error: true);
    } else if (_discountCodes.containsKey(code)) {
      setState(() => _appliedCode = code);
      showMessage(context, tr('Discount applied: 10% off', 'تم تطبيق خصم 10%'));
    } else {
      setState(() => _appliedCode = null);
      showMessage(context, tr('This code is not valid', 'هذا الكود غير صالح'), error: true);
    }
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Empty the cart?', 'إفراغ السلة؟')),
        content: Text(tr('All items will be removed.', 'سيتم حذف كل المنتجات.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel', 'إلغاء'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Empty', 'إفراغ'))),
        ],
      ),
    );
    if (ok == true) {
      AppState.cart.value = [];
      setState(() => _appliedCode = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return ValueListenableBuilder<List<Map<String, dynamic>>>(
      valueListenable: AppState.cart,
      builder: (context, cart, _) {
        final subtotal = cart.fold<double>(
          0,
          (sum, item) => sum + toNum(item['price']) * ((item['quantity'] ?? 1) as int),
        );
        final discount = subtotal * (_discountCodes[_appliedCode] ?? 0);
        final total = subtotal - discount;

        return Scaffold(
          appBar: AppBar(
            title: Text(tr('My Cart', 'سلة المشتريات')),
            actions: [
              if (cart.isNotEmpty)
                IconButton(
                  tooltip: tr('Empty cart', 'إفراغ السلة'),
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: _confirmClear,
                ),
            ],
          ),
          body: cart.isEmpty
              ? EmptyState(
                  icon: Icons.shopping_cart_outlined,
                  message: tr('Your cart is empty', 'سلتك فارغة'),
                  actionLabel: tr('Browse products', 'تصفح المنتجات'),
                  onAction: () => AppState.tabIndex.value = 0,
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: cart.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final item = cart[i];
                          final qty = (item['quantity'] ?? 1) as int;
                          return Dismissible(
                            key: ValueKey(item['id']),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: AlignmentDirectional.centerEnd,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: Colors.red.shade400,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) {
                              AppState.removeFromCart(i);
                              showMessage(context, tr('${item['name']} removed', 'تم حذف ${item['name']}'),
                                  action: SnackBarAction(
                                    label: tr('UNDO', 'تراجع'),
                                    textColor: Colors.lightGreenAccent,
                                    onPressed: () {
                                      final list = List<Map<String, dynamic>>.from(AppState.cart.value);
                                      list.insert(i.clamp(0, list.length), item);
                                      AppState.cart.value = list;
                                    },
                                  ));
                            },
                            child: Card(
                              margin: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        color: Colors.white,
                                        child: NetImage(item['photoUrl'], width: 64, height: 64, fit: BoxFit.contain),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(item['name'].toString(),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(fontWeight: FontWeight.w600)),
                                          const SizedBox(height: 4),
                                          Text(priceRange(toNum(item['price'])),
                                              style: TextStyle(color: primary, fontSize: 12.5)),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              visualDensity: VisualDensity.compact,
                                              tooltip: tr('Remove one', 'إزالة واحد'),
                                              icon: Icon(qty == 1 ? Icons.delete_outline : Icons.remove_circle_outline),
                                              onPressed: () => AppState.updateQuantity(i, qty - 1),
                                            ),
                                            Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                            IconButton(
                                              visualDensity: VisualDensity.compact,
                                              tooltip: tr('Add one', 'إضافة واحد'),
                                              icon: Icon(Icons.add_circle_outline, color: primary),
                                              onPressed: () => AppState.updateQuantity(i, qty + 1),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    _summary(subtotal, discount, total, cart),
                  ],
                ),
        );
      },
    );
  }

  Widget _summary(double subtotal, double discount, double total, List<Map<String, dynamic>> cart) {
    final primary = Theme.of(context).colorScheme.primary;
    return Material(
      elevation: 8,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => _applyCode(),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: tr('Discount code', 'كود الخصم'),
                  prefixIcon: const Icon(Icons.local_offer_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  suffixIcon: TextButton(onPressed: _applyCode, child: Text(tr('Apply', 'تطبيق'))),
                ),
              ),
              const SizedBox(height: 10),
              _row(tr('Items', 'المنتجات'), '${AppState.cartCount}'),
              if (discount > 0) _row(tr('Discount ($_appliedCode)', 'الخصم ($_appliedCode)'), '- ${formatEgp(discount)}'),
              _row(
                tr('Estimated total', 'الإجمالي التقريبي'),
                '${formatEgp((total * 0.9).roundToDouble())} – ${formatEgp((total * 1.1).roundToDouble())}',
                bold: true,
              ),
              Text(
                tr('Final prices come from the supermarkets\' offers.', 'السعر النهائي حسب عروض السوبر ماركت.'),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(tr('Checkout', 'إتمام الطلب'), style: const TextStyle(fontSize: 16)),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CheckoutScreen(
                        totalPrice: total,
                        cartItems: List<Map<String, dynamic>>.from(cart),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
            Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
      );
}
