import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aha/app_state.dart';
import 'package:aha/pages/offers_screen.dart';
import 'package:aha/utils/ui.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  static const routeName = '/orders';

  static String _date(dynamic raw) {
    final d = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.day}/${d.month}/${d.year} · ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: Text(tr('My Orders', 'طلباتي'))),
      body: user == null
          ? const SizedBox()
          : StreamBuilder<List<Map<String, dynamic>>>(
              stream: Supabase.instance.client
                  .from('orders')
                  .stream(primaryKey: ['id'])
                  .eq('user_id', user.id)
                  .order('created_at', ascending: false),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return EmptyState(icon: Icons.wifi_off, message: friendlyError(snapshot.error!));
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final orders = snapshot.data!;
                if (orders.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    message: tr('No orders yet', 'لا توجد طلبات بعد'),
                    actionLabel: tr('Start shopping', 'ابدأ التسوق'),
                    onAction: () {
                      Navigator.pop(context);
                      AppState.tabIndex.value = 0;
                    },
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: orders.length,
                  itemBuilder: (context, i) => _OrderCard(order: orders[i], date: _date(orders[i]['created_at'])),
                );
              },
            ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final String date;
  const _OrderCard({required this.order, required this.date});

  @override
  Widget build(BuildContext context) {
    final selected = order['final_status'] == 'selected';
    final color = selected ? const Color(0xFF2E7D32) : Colors.orange.shade700;
    final names = asList(order['item_names']).map((e) => e.toString()).toList();
    final orderId = order['id'].toString();

    void open() => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => OffersScreen(orderId: orderId)),
        );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${tr('Order', 'طلب')} #${orderId.substring(0, 8)}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      selected ? tr('Offer chosen', 'تم اختيار عرض') : tr('Waiting for offers', 'في انتظار العروض'),
                      style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
              if (date.isNotEmpty) Text(date, style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
              const SizedBox(height: 8),
              if (names.isNotEmpty)
                Text(
                  names.join(' • '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    selected && order['selected_total_price'] != null
                        ? '${tr('Total', 'الإجمالي')}: ${formatEgp(toNum(order['selected_total_price']))}'
                        : '${tr('Estimated', 'تقريبي')}: ${formatEgp(toNum(order['total_price']))}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: open,
                    icon: const Icon(Icons.local_offer_outlined, size: 18),
                    label: Text(tr('View offers', 'عرض العروض')),
                  ),
                ],
              ),
              if (selected && order['selected_market_name'] != null)
                Text('${tr('From', 'من')}: ${order['selected_market_name']}',
                    style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
