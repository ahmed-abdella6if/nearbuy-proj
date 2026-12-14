import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aha/app_state.dart';
import 'package:aha/pages/offers_screen.dart';
import 'package:aha/utils/governorates.dart';
import 'package:aha/utils/ui.dart';

/// Maps what the phone's geocoder returns ("Gharbia Governorate",
/// "محافظة الغربية", "Al Gharbiyah", ...) to the one name supermarkets use.
String normalizeGovernorate(String? gov) => findGovernorate(gov)?.name ?? 'Unknown';

class CheckoutScreen extends StatefulWidget {
  final double totalPrice;
  final List<Map<String, dynamic>> cartItems;

  const CheckoutScreen({super.key, required this.totalPrice, required this.cartItems});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _supabase = Supabase.instance.client;
  final _address = TextEditingController();

  // From GPS
  double? gpsLat;
  double? gpsLng;
  String? gpsGovernorate; // what GPS (or its fallback) decided
  String source = 'gps'; // how the governorate was found

  // Typed by the customer
  bool manual = false;
  String? manualGovernorate;

  bool placing = false;
  bool locating = true;
  String? locationError;
  bool openSettings = false;

  @override
  void initState() {
    super.initState();
    _address.text = (AppState.profile.value?['address'] ?? '').toString();
    _getLocation();
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  String? get governorate => manual ? manualGovernorate : gpsGovernorate;
  bool get addressRequired => manual || gpsLat == null;
  bool get canConfirm =>
      !placing &&
      governorate != null &&
      (manual || gpsLat != null) &&
      (!addressRequired || _address.text.trim().length >= 5);

  Future<void> _getLocation() async {
    setState(() {
      locating = true;
      locationError = null;
      openSettings = false;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw _LocationIssue(tr('Location (GPS) is off. Turn it on, or type your address below.',
            'الموقع (GPS) مغلق. شغّله أو اكتب عنوانك بالأسفل.'), settings: true);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw _LocationIssue(tr('Location permission was not given. Allow it, or type your address below.',
            'لم يتم السماح بالموقع. اسمح به أو اكتب عنوانك بالأسفل.'));
      }
      if (permission == LocationPermission.deniedForever) {
        throw _LocationIssue(tr('Location is blocked in the phone settings. Allow it, or type your address below.',
            'الموقع ممنوع من إعدادات الهاتف. اسمح به أو اكتب عنوانك بالأسفل.'), settings: true);
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
      );
      final (gov, how) = await _governorateFor(position.latitude, position.longitude);

      if (!mounted) return;
      setState(() {
        gpsLat = position.latitude;
        gpsLng = position.longitude;
        gpsGovernorate = gov;
        source = how;
        locating = false;
      });
    } on _LocationIssue catch (e) {
      _locationFailed(e.message, settings: e.settings);
    } catch (_) {
      _locationFailed(tr('Could not find your location. Try again, or type your address below.',
          'تعذر تحديد موقعك. حاول مرة أخرى أو اكتب عنوانك بالأسفل.'));
    }
  }

  void _locationFailed(String message, {bool settings = false}) {
    if (!mounted) return;
    setState(() {
      locating = false;
      locationError = message;
      openSettings = settings;
      manual = true; // let the customer type it straight away
    });
  }

  /// Which governorate a GPS point is in:
  /// 1. the phone's own place lookup (needs internet);
  /// 2. otherwise the governorate of a supermarket within 15 km;
  /// 3. otherwise the governorate whose capital is nearest.
  Future<(String, String)> _governorateFor(double lat, double lng) async {
    if (!kIsWeb) {
      try {
        final places = await placemarkFromCoordinates(lat, lng).timeout(const Duration(seconds: 8));
        for (final p in places) {
          final g = findGovernorate(p.administrativeArea) ?? findGovernorate(p.subAdministrativeArea);
          if (g != null) return (g.name, 'gps');
        }
      } catch (_) {}
    }

    try {
      final markets = await _supabase
          .from('supermarkets')
          .select('lat, lng, governorate')
          .not('lat', 'is', null)
          .not('governorate', 'is', null);
      Map<String, dynamic>? nearest;
      var best = double.infinity;
      for (final m in markets) {
        final d = distanceKm(lat, lng, toNum(m['lat']).toDouble(), toNum(m['lng']).toDouble());
        if (d < best) {
          best = d;
          nearest = m;
        }
      }
      if (nearest != null && best <= 15) {
        final g = findGovernorate(nearest['governorate'].toString());
        return (g?.name ?? nearest['governorate'].toString(), 'nearest_supermarket');
      }
    } catch (_) {}

    var closest = governorates.first;
    var best = double.infinity;
    for (final g in governorates) {
      final d = distanceKm(lat, lng, g.lat, g.lng);
      if (d < best) {
        best = d;
        closest = g;
      }
    }
    return (closest.name, 'nearest_city');
  }

  String _govLabel(String? name) {
    final g = governorateByName(name);
    if (g == null) return name ?? '';
    return AppState.language.value == 'ar' ? g.arabic : g.name;
  }

  Future<void> _placeOrder() async {
    final user = _supabase.auth.currentUser;
    if (user == null || !canConfirm) return;

    // Typed address without GPS: use the governorate's capital as the map point.
    final gov = governorateByName(governorate);
    final lat = !manual ? gpsLat : (gpsLat ?? gov?.lat);
    final lng = !manual ? gpsLng : (gpsLng ?? gov?.lng);

    setState(() => placing = true);
    try {
      final userData = await _supabase.from('Users').select('name, phone').eq('id', user.id).maybeSingle();
      final name = userData?['name'] ?? user.email;

      final inserted = await _supabase
          .from('orders')
          .insert({
            'user_id': user.id,
            'user_name': name,
            'customer_name': name,
            'customer_phone': userData?['phone'],
            'user_lat': lat,
            'user_lng': lng,
            'governorate': governorate,
            'delivery_address': _address.text.trim().isEmpty ? null : _address.text.trim(),
            'location_source': manual ? 'manual' : source,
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
    final total = widget.totalPrice;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Checkout', 'إتمام الطلب'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            icon: Icons.location_on_outlined,
            title: tr('Delivery location', 'موقع التوصيل'),
            child: _locationBody(),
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
              Icon(Icons.radio_button_checked, color: Theme.of(context).colorScheme.primary),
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
                  style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: canConfirm ? _placeOrder : null,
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

  Widget _locationBody() {
    final primary = Theme.of(context).colorScheme.primary;

    final gpsStatus = locating
        ? Row(children: [
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Expanded(child: Text(tr('Finding your location...', 'جاري تحديد موقعك...'))),
          ])
        : gpsLat != null
            ? Row(children: [
                Icon(Icons.my_location, color: primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('Your location · ${_govLabel(gpsGovernorate)}', 'موقعك الحالي · ${_govLabel(gpsGovernorate)}'),
                    style: TextStyle(fontWeight: manual ? FontWeight.normal : FontWeight.w600),
                  ),
                ),
              ])
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(locationError ?? '', style: TextStyle(color: Colors.red.shade700)),
                  Wrap(spacing: 8, children: [
                    TextButton.icon(
                      onPressed: _getLocation,
                      icon: const Icon(Icons.refresh),
                      label: Text(tr('Try GPS again', 'حاول بالـ GPS مرة أخرى')),
                    ),
                    if (openSettings)
                      TextButton(
                        onPressed: () => Geolocator.openLocationSettings(),
                        child: Text(tr('Open settings', 'فتح الإعدادات')),
                      ),
                  ]),
                ],
              );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        gpsStatus,
        const SizedBox(height: 8),
        if (gpsLat != null || locating)
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: false, icon: const Icon(Icons.gps_fixed, size: 18), label: Text(tr('Use GPS', 'استخدم GPS'))),
              ButtonSegment(value: true, icon: const Icon(Icons.edit_location_alt_outlined, size: 18), label: Text(tr('Type it', 'اكتبه بنفسك'))),
            ],
            selected: {manual},
            onSelectionChanged: (s) => setState(() {
              manual = s.first;
              if (manual) manualGovernorate ??= gpsGovernorate;
            }),
          ),
        if (manual) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: manualGovernorate,
            isExpanded: true,
            menuMaxHeight: 420,
            decoration: InputDecoration(
              labelText: tr('Governorate', 'المحافظة'),
              prefixIcon: const Icon(Icons.map_outlined),
              filled: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
            items: [
              for (final g in governorates)
                DropdownMenuItem(value: g.name, child: Text(_govLabel(g.name))),
            ],
            onChanged: (v) => setState(() => manualGovernorate = v),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _address,
          minLines: 1,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: addressRequired
                ? tr('Address (city, street, building)', 'العنوان (المدينة، الشارع، العمارة)')
                : tr('Address details (optional)', 'تفاصيل العنوان (اختياري)'),
            hintText: tr('e.g. Tanta, El Galaa St., building 5, floor 2', 'مثال: طنطا، شارع الجلاء، عمارة 5، الدور 2'),
            prefixIcon: const Icon(Icons.home_outlined),
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        if (manual && manualGovernorate == null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(tr('Choose your governorate to continue.', 'اختر محافظتك للمتابعة.'),
                style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
          ),
      ],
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
