import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:aha/utils/ui.dart';

const _offerSelect = '''
  id, order_id, status, response_items, total_price, notes, distance_km,
  estimated_delivery_time, created_at,
  supermarkets ( id, name, owner_name, governorate, lat, lng )
''';

class OffersScreen extends StatefulWidget {
  final String orderId;
  const OffersScreen({super.key, required this.orderId});

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  final supabase = Supabase.instance.client;
  String? selectedOfferId;
  List<Map<String, dynamic>> offers = [];
  bool loading = true;
  String? error;
  String? choosingId;
  RealtimeChannel? channel;

  @override
  void initState() {
    super.initState();
    _load();
    _listen();
  }

  @override
  void dispose() {
    channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final order = await supabase.from('orders').select('selected_response_id').eq('id', widget.orderId).single();
      final data = await supabase
          .from('order_responses')
          .select(_offerSelect)
          .eq('order_id', widget.orderId)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        selectedOfferId = order['selected_response_id']?.toString();
        offers = List<Map<String, dynamic>>.from(data);
        loading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = friendlyError(e);
      });
    }
  }

  void _listen() {
    channel = supabase
        .channel('offers-${widget.orderId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'order_responses',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'order_id', value: widget.orderId),
          callback: (payload) async {
            try {
              final row = await supabase.from('order_responses').select(_offerSelect).eq('id', payload.newRecord['id']).single();
              if (!mounted) return;
              setState(() {
                offers.removeWhere((e) => e['id'] == row['id']);
                offers.insert(0, row);
              });
            } catch (_) {}
          },
        )
        .subscribe();
  }

  Future<void> _choose(Map<String, dynamic> offer) async {
    final market = offer['supermarkets'];
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Choose this offer?', 'اختيار هذا العرض؟')),
        content: Text(
          '${market?['name'] ?? ''}\n${formatEgp(toNum(offer['total_price']))} · ${_deliveryTime(offer['estimated_delivery_time'])}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel', 'إلغاء'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Choose', 'اختيار'))),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => choosingId = offer['id'].toString());
    try {
      await supabase.from('orders').update({
        'selected_response_id': offer['id'],
        'final_status': 'selected',
        'selected_market_name': market?['name'],
        'selected_distance_km': offer['distance_km'],
        'selected_total_price': offer['total_price'],
        'selected_delivery_time': offer['estimated_delivery_time'],
      }).eq('id', widget.orderId);
      if (!mounted) return;
      setState(() => selectedOfferId = offer['id'].toString());
      showMessage(context, tr('Offer chosen! ${market?['name'] ?? 'The supermarket'} will deliver your order.',
          'تم اختيار العرض! سيقوم ${market?['name'] ?? 'السوبر ماركت'} بتوصيل طلبك.'));
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => choosingId = null);
    }
  }

  String _deliveryTime(dynamic raw) {
    if (raw == null) return tr('N/A', 'غير محدد');
    final minutes = double.tryParse(raw.toString());
    if (minutes == null) return raw.toString();
    final total = minutes.toInt();
    if (total < 60) return tr('$total min', '$total دقيقة');
    final h = total ~/ 60, m = total % 60;
    return m == 0 ? tr('$h h', '$h ساعة') : tr('$h h $m min', '$h ساعة $m دقيقة');
  }

  (String, Color) _status(String s) => switch (s) {
        'accepted' => (tr('All items available', 'كل المنتجات متوفرة'), const Color(0xFF2E7D32)),
        'partially_accepted' => (tr('Some items available', 'بعض المنتجات متوفرة'), Colors.orange.shade700),
        'declined' => (tr('Declined', 'مرفوض'), Colors.red),
        _ => (tr('Pending', 'قيد الانتظار'), Colors.grey),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Offers', 'العروض'))),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? EmptyState(icon: Icons.wifi_off, message: error!, actionLabel: tr('Try again', 'حاول مرة أخرى'), onAction: () {
                  setState(() => loading = true);
                  _load();
                })
              : RefreshIndicator(
                  onRefresh: _load,
                  child: offers.isEmpty
                      ? ListView(children: [
                          const SizedBox(height: 100),
                          EmptyState(
                            icon: Icons.hourglass_top,
                            message: tr('No offers yet.\nSupermarkets near you will reply soon — this page updates by itself.',
                                'لا توجد عروض بعد.\nستصلك ردود السوبر ماركت قريباً — الصفحة تتحدث تلقائياً.'),
                          ),
                        ])
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: offers.length,
                          itemBuilder: (context, i) => _offerCard(offers[i]),
                        ),
                ),
    );
  }

  Widget _offerCard(Map<String, dynamic> offer) {
    final primary = Theme.of(context).colorScheme.primary;
    final market = offer['supermarkets'];
    final status = (offer['status'] ?? 'pending').toString();
    final (statusLabel, statusColor) = _status(status);
    final items = asList(offer['response_items']).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final available = items.where((e) => e['available'] == true).length;
    final isSelected = selectedOfferId == offer['id'].toString();
    final notes = (offer['notes'] ?? '').toString().trim();
    final lat = market?['lat'], lng = market?['lng'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isSelected ? BorderSide(color: primary, width: 2) : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(backgroundColor: primary.withValues(alpha: 0.12), child: Icon(Icons.storefront, color: primary)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text((market?['name'] ?? tr('Supermarket', 'سوبر ماركت')).toString(),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                if (lat != null && lng != null)
                  IconButton(
                    tooltip: tr('Open in Maps', 'فتح في الخريطة'),
                    icon: Icon(Icons.map_outlined, color: primary),
                    onPressed: () => launchUrl(
                      Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng'),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _info(Icons.payments_outlined, formatEgp(toNum(offer['total_price'])), bold: true),
                _info(Icons.schedule, _deliveryTime(offer['estimated_delivery_time'])),
                if (offer['distance_km'] != null)
                  _info(Icons.near_me_outlined, '${toNum(offer['distance_km']).toStringAsFixed(1)} ${tr('km', 'كم')}'),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(
                items.isEmpty ? statusLabel : '$statusLabel ($available/${items.length})',
                style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12.5),
              ),
            ),
            if (items.isNotEmpty)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(tr('Item details', 'تفاصيل المنتجات'), style: const TextStyle(fontWeight: FontWeight.w600)),
                  children: [
                    for (final item in items)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          item['available'] == true ? Icons.check_circle : Icons.cancel,
                          color: item['available'] == true ? Colors.green : Colors.red,
                        ),
                        title: Text('${item['quantity'] ?? 1}× ${item['name'] ?? ''}'),
                        trailing: Text(
                          item['available'] == true ? formatEgp(toNum(item['price'])) : tr('Unavailable', 'غير متوفر'),
                          style: TextStyle(
                            color: item['available'] == true ? null : Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (notes.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                child: Text('📝 $notes'),
              ),
            if (status != 'declined') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: isSelected
                    ? OutlinedButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.check),
                        label: Text(tr('Chosen offer', 'العرض المختار')),
                      )
                    : FilledButton(
                        style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        onPressed: choosingId != null ? null : () => _choose(offer),
                        child: choosingId == offer['id'].toString()
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(selectedOfferId == null ? tr('Choose this offer', 'اختر هذا العرض') : tr('Switch to this offer', 'التبديل لهذا العرض')),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String text, {bool bold = false}) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal, fontSize: bold ? 16 : 14)),
        ],
      );
}
