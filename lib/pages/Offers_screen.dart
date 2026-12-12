import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aha/app_state.dart';
class OffersScreen extends StatefulWidget {
  final String orderId;

  const OffersScreen({
    super.key,
    required this.orderId,
  });

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  final supabase = Supabase.instance.client;
  String? selectedOfferId;
  List<Map<String, dynamic>> offers = [];
  bool loading = true;

  RealtimeChannel? channel;

  @override
  void initState() {
    super.initState();
    _loadOffers();
    _listenToOffers();
  }
  Future<void> _acceptOffer(Map<String, dynamic> offer) async {
    final orderId = widget.orderId;

    final response = await supabase
        .from('orders')
        .update({
      'selected_response_id': offer['id'],
      'final_status': 'selected',
    })
        .eq('id', orderId)
        .select()
        .single();
    setState(() {
      selectedOfferId = offer['id'];
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Offer accepted ✔")),
      );
      Navigator.pop(context);
    }

  }


  @override
  void dispose() {
    channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadOffers() async {

    final order = await supabase
        .from('orders')
        .select('selected_response_id')
        .eq('id', widget.orderId)
        .single();

    selectedOfferId = order['selected_response_id'];

    final data = await supabase
        .from('order_responses')
        .select('''
        id,
        order_id,
        status,
        response_items,
        total_price,
        notes,
        distance_km,
        estimated_delivery_time,
        created_at,
        supermarkets (
          id,
          name,
          owner_name,
          governorate,
          lat,
          lng
        )
      ''')
        .eq('order_id', widget.orderId)
        .order('created_at', ascending: false);

    setState(() {
      offers = List<Map<String, dynamic>>.from(data);
      loading = false;
    });
  }

  void _listenToOffers() {
    channel = supabase.channel('offers-live-${widget.orderId}');

    channel!
        .onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'order_responses',
      callback: (payload) async {
        if (payload.newRecord['order_id'].toString() ==
            widget.orderId.toString()) {
          final response = await supabase
              .from('order_responses')
              .select('''
                id,
                order_id,
                status,
                response_items,
                total_price,
                notes,
                distance_km,
                estimated_delivery_time,
                created_at,
                supermarkets (
                  id,
                  name,
                  owner_name,
                  governorate,
                  lat,
                  lng
                )
              ''')
              .eq('id', payload.newRecord['id'])
              .single();

          setState(() {
            offers.removeWhere((e) => e['id'] == response['id']);
            offers.insert(0, response);
          });
        }
      },
    )
        .subscribe();
  }

  Future<void> _selectOffer(Map<String, dynamic> offer) async {
    final supermarket = offer['supermarkets'];

    await supabase.from('orders').update({
      'selected_response_id': offer['id'],
      'final_status': 'selected',
      'selected_market_name': supermarket?['name'] ?? 'Unknown',
      'selected_distance_km': offer['distance_km'],
      'selected_total_price': offer['total_price'],
      'selected_delivery_time': offer['estimated_delivery_time'],
    }).eq('id', widget.orderId);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Offer selected ✔")),
      );
      Navigator.pop(context);
    }
  }

  /// Formats "30" or "30.5" → "30 mins" / "1 hr 30 mins"
  String _formatDeliveryTime(dynamic raw) {
    if (raw == null) return 'N/A';

    final minutes = double.tryParse(raw.toString());
    if (minutes == null) return raw.toString(); // already a string like "30-45 mins"

    final totalMins = minutes.toInt();

    if (totalMins < 60) {
      return '$totalMins mins';
    } else {
      final hrs = totalMins ~/ 60;
      final mins = totalMins % 60;
      return mins == 0 ? '$hrs hr' : '$hrs hr $mins mins';
    }
  }

  /// Builds a Google Maps URL from lat/lng
  String _mapsUrl(dynamic lat, dynamic lng) {
    return 'https://www.google.com/maps?q=$lat,$lng';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return const Color(0xFF2E7D32);
      case 'partially_accepted':
        return Colors.orange;
      case 'declined':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppState.isDarkMode.value;

    return Scaffold(
      backgroundColor:
      isDark ? const Color(0xFF121212) : Colors.white,

      appBar: AppBar(
        backgroundColor:
        isDark ? const Color(0xFF1E1E1E) : Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(
          color:
          isDark ? Colors.white : const Color(0xFF006400),
        ),
        title: Text(
          "Offers",
          style: TextStyle(
            color: isDark
                ? Colors.white
                : const Color(0xFF006400),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: loading
          ? const Center(
        child: CircularProgressIndicator(),
      )
          : offers.isEmpty
          ? Center(
        child: Text(
          "No offers yet",
          style: TextStyle(
            color:
            isDark ? Colors.white : Colors.black,
          ),
        ),
      )
          : ListView.builder(
        itemCount: offers.length,
        itemBuilder: (context, index) {
          final offer = offers[index];
          final supermarket =
          offer['supermarkets'];
          final status =
              offer['status'] ?? 'pending';
          final items = List<Map<String, dynamic>>.from(
            offer['response_items'] ?? [],
          );

          final availableCount = items
              .where((e) => e['available'] == true)
              .length;

          final unavailableCount =
              items.length - availableCount;

          final supermarketName =
              supermarket?['name'] ??
                  'Unknown supermarket';

          final ownerName =
              supermarket?['owner_name'] ??
                  'Unknown owner';

          final lat = supermarket?['lat'];
          final lng = supermarket?['lng'];

          final hasLocation =
              lat != null && lng != null;

          return Card(
            color: isDark
                ? const Color(0xFF1E1E1E)
                : Colors.white,
            margin: const EdgeInsets.all(10),
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius:
              BorderRadius.circular(14),
            ),
            child: Padding(
              padding:
              const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    supermarketName,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight:
                      FontWeight.bold,
                      color: isDark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    "Owner: $ownerName",
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? Colors.white70
                          : Colors.grey,
                    ),
                  ),

                  if (hasLocation)
                    GestureDetector(
                      onTap: () async {
                        final url = Uri.parse(
                          _mapsUrl(lat, lng),
                        );

                        if (await canLaunchUrl(
                            url)) {
                          await launchUrl(
                            url,
                            mode: LaunchMode
                                .externalApplication,
                          );
                        }
                      },
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 16,
                            color:
                            Color(0xFF006400),
                          ),

                          const SizedBox(
                              width: 4),

                          Text(
                            "${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}",
                            style:
                            const TextStyle(
                              fontSize: 13,
                              color: Color(
                                  0xFF006400),
                              decoration:
                              TextDecoration
                                  .underline,
                            ),
                          ),

                          const SizedBox(
                              width: 4),

                          Text(
                            "(View on Maps)",
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors
                                  .white54
                                  : Colors
                                  .grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const Divider(height: 16),

                  Text(
                    "Total: ${offer['total_price']} EGP",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight:
                      FontWeight.bold,
                      color: isDark
                          ? Colors.white
                          : Colors.black,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 16,
                        color: Colors.grey,
                      ),

                      const SizedBox(
                          width: 4),

                      Text(
                        "Delivery: ${_formatDeliveryTime(offer['estimated_delivery_time'])}",
                        style: TextStyle(
                          color: isDark
                              ? Colors.white70
                              : Colors.black87,
                        ),
                      ),
                    ],
                  ),

                  if (offer['distance_km'] !=
                      null)
                    Row(
                      children: [
                        const Icon(
                          Icons.directions,
                          size: 16,
                          color: Colors.grey,
                        ),

                        const SizedBox(
                            width: 4),

                        Text(
                          "Distance: ${offer['distance_km']} km",
                          style: TextStyle(
                            color: isDark
                                ? Colors
                                .white70
                                : Colors
                                .black87,
                          ),
                        ),
                      ],
                    ),

                  const SizedBox(height: 5),

                  Text(
                    offer['notes'] ??
                        "No notes",
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? Colors.white70
                          : Colors.black54,
                    ),
                  ),

                  const SizedBox(height: 10),

                  Container(
                    padding:
                    const EdgeInsets
                        .symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration:
                    BoxDecoration(
                      color:
                      _statusColor(status),
                      borderRadius:
                      BorderRadius
                          .circular(
                          20),
                    ),
                    child: Text(
                      status.replaceAll(
                          '_', ' '),
                      style:
                      const TextStyle(
                        color:
                        Colors.white,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (items.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "Available: $availableCount • Unavailable: $unavailableCount",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      "Products Status",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? Colors.white
                            : Colors.black,
                      ),
                    ),

                    const SizedBox(height: 8),

                    ...items.map((item) {
                      final available =
                          item['available'] == true;

                      return Container(
                        margin: const EdgeInsets.only(
                          bottom: 8,
                        ),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: available
                              ? Colors.green.withOpacity(0.1)
                              : Colors.red.withOpacity(0.1),
                          borderRadius:
                          BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              available
                                  ? Icons.check_circle
                                  : Icons.cancel,
                              color: available
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['name'] ?? '',
                                    style: TextStyle(
                                      fontWeight:
                                      FontWeight.bold,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Qty: ${item['quantity']}",
                                  ),
                                  if (available)
                                    Text(
                                      "Price: ${item['price']} EGP",
                                      style:
                                      const TextStyle(
                                        color: Colors.green,
                                        fontWeight:
                                        FontWeight.bold,
                                      ),
                                    )
                                  else
                                    const Text(
                                      "Unavailable",
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontWeight:
                                        FontWeight.bold,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 15),

                  if ((status == 'accepted' ||
                      status == 'partially_accepted') &&
                      offer['notes'] != null &&
                      offer['notes'].toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.orange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "Supermarket Note: ${offer['notes']}",
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? Colors.white
                                : Colors.black87,
                          ),
                        ),
                      ),
                    ),

                  const SizedBox(height: 15),

                  if (status != 'declined')
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: selectedOfferId == offer['id']
                            ? null
                            : () => _acceptOffer(offer),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                          selectedOfferId == offer['id']
                              ? Colors.grey
                              : const Color(0xFF006400),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          selectedOfferId == offer['id']
                              ? "Selected ✓"
                              : "Select Offer",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}