import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aha/app_state.dart';
import 'package:aha/pages/offers_screen.dart';
import 'package:aha/utils/ui.dart';

/// Maps what the phone's geocoder returns ("Gharbia Governorate",
/// "محافظة الغربية", "Al Gharbiyah", ...) to the one name supermarkets use.
String normalizeGovernorate(String? gov) {
  final g = (gov ?? '').toLowerCase();
  if (g.contains('gharb') || g.contains('غربي')) return 'Gharbia';
  if (g.contains('cairo') || g.contains('قاهر')) return 'Cairo';
  if (g.contains('giza') || g.contains('جيز')) return 'Giza';
  if (g.contains('alex') || g.contains('سكندري')) return 'Alexandria';
  return (gov == null || gov.isEmpty) ? 'Unknown' : gov;
}

class CheckoutScreen extends StatefulWidget {
  final double totalPrice;
  final List<Map<String, dynamic>> cartItems;

  const CheckoutScreen({super.key, required this.totalPrice, required this.cartItems});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  double? lat;
  double? lng;
  String? governorate;

  bool placing = false;
  bool locating = true;
  String? locationError;
  bool openSettings = false;

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  Future<void> _getLocation() async {
    setState(() {
      locating = true;
      locationError = null;
      openSettings = false;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw _LocationIssue(tr('Please turn on location (GPS).', 'من فضلك شغّل الموقع (GPS).'), settings: true);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw _LocationIssue(tr('Location permission is needed so supermarkets near you can see your order.',
            'نحتاج إذن الموقع حتى ترى السوبر ماركت القريبة طلبك.'));
      }
      if (permission == LocationPermission.deniedForever) {
        throw _LocationIssue(tr('Location permission is blocked. Allow it in the phone settings.',
            'إذن الموقع مرفوض. فعّله من إعدادات الهاتف.'), settings: true);
      }

      final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

      String gov = 'Unknown';
      if (!kIsWeb) {
        try {
          final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
          gov = normalizeGovernorate(placemarks.first.administrativeArea);
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        lat = position.latitude;
        lng = position.longitude;
        governorate = gov;
        locating = false;
      });
    } on _LocationIssue catch (e) {
      if (!mounted) return;
      setState(() {
        locating = false;
        locationError = e.message;
        openSettings = e.settings;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        locating = false;
        locationError = tr('Could not get your location. Please try again.', 'تعذر تحديد موقعك. حاول مرة أخرى.');
      });
    }
  }

  Future<void> _placeOrder() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;
    if (user == null || lat == null || lng == null) return;

    setState(() => placing = true);
    try {
      final userData = await supabase.from('Users').select('name, phone').eq('id', user.id).maybeSingle();
      final name = userData?['name'] ?? user.email;

      final inserted = await supabase
          .from('orders')
          .insert({
            'user_id': user.id,
            'user_name': name,
            'customer_name': name,
            'customer_phone': userData?['phone'],
            'user_lat': lat,
            'user_lng': lng,
            'governorate': governorate,
            'items': widget.cartItems,
            'item_names': widget.cartItems.map((i) => i['name'].toString()).toList(),
            'total_price': double.parse(widget.totalPrice.toStringAsFixed(2)),
            'status': 'pending',
            'final_status': 'pending',
          })
          .select('id')
          .single();

      AppState.cart.value = [];
      if (!mounted) return;
      showMessage(context, tr('Order sent! Supermarkets near you will send offers.',
          'تم إرسال الطلب! ستصلك عروض من السوبر ماركت القريبة.'));
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => OffersScreen(orderId: inserted['id'].toString())),
      );
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final total = widget.totalPrice;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Checkout', 'إتمام الطلب'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            icon: Icons.location_on_outlined,
            title: tr('Delivery location', 'موقع التوصيل'),
            child: locating
                ? Row(children: [
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 10),
                    Text(tr('Finding your location...', 'جاري تحديد موقعك...')),
                  ])
                : lat != null
                    ? Row(children: [
                        Icon(Icons.check_circle, color: primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(governorate == null || governorate == 'Unknown'
                              ? tr('Location ready', 'تم تحديد الموقع')
                              : tr('Location ready · $governorate', 'تم تحديد الموقع · $governorate')),
                        ),
                      ])
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(locationError ?? '', style: TextStyle(color: Colors.red.shade700)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, children: [
                            OutlinedButton.icon(
                              onPressed: _getLocation,
                              icon: const Icon(Icons.refresh),
                              label: Text(tr('Try again', 'حاول مرة أخرى')),
                            ),
                            if (openSettings)
                              TextButton(
                                onPressed: () => Geolocator.openLocationSettings(),
                                child: Text(tr('Open settings', 'فتح الإعدادات')),
                              ),
                          ]),
                        ],
                      ),
          ),
          _section(
            icon: Icons.receipt_long_outlined,
            title: tr('Order summary', 'ملخص الطلب'),
            child: Column(
              children: [
                for (final item in widget.cartItems)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Text('${item['quantity'] ?? 1}×  ', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Expanded(child: Text(item['name'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ]),
                  ),
              ],
            ),
          ),
          _section(
            icon: Icons.payments_outlined,
            title: tr('Payment', 'الدفع'),
            child: Row(children: [
              Icon(Icons.radio_button_checked, color: primary),
              const SizedBox(width: 8),
              Text(tr('Cash on delivery', 'الدفع عند الاستلام')),
            ]),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr('Estimated total', 'الإجمالي التقريبي'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('${formatEgp((total * 0.9).roundToDouble())} – ${formatEgp((total * 1.1).roundToDouble())}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: (placing || lat == null) ? null : _placeOrder,
                  child: placing
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(tr('Confirm order', 'تأكيد الطلب'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section({required IconData icon, required String title, required Widget child}) {
    final primary = Theme.of(context).colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: primary),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _LocationIssue implements Exception {
  final String message;
  final bool settings;
  _LocationIssue(this.message, {this.settings = false});
}
