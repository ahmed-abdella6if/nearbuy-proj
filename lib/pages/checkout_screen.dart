import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';        // ← ADD
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:aha/app_state.dart';
import 'package:aha/pages/offers_screen.dart';
// ← REMOVE dart:html import

class CheckoutScreen extends StatefulWidget {
  final double totalPrice;
  final List<Map<String, dynamic>> cartItems;

  const CheckoutScreen({
    super.key,
    required this.totalPrice,
    required this.cartItems,
  });

  @override
  State<CheckoutScreen> createState() =>
      _CheckoutScreenState();
}

class _CheckoutScreenState
    extends State<CheckoutScreen> {

  double? lat;
  double? lng;
  String? governorate;

  bool loading = false;
  bool locationLoading = true;
  String? locationError; // 👈 ADD THIS LINE

  String paymentMethod = "cash";

  @override
  void initState() {
    super.initState();
    print("=== CHECKOUT SCREEN INIT ===");

    _getLocation();
  }
  String normalizeGovernorate(String? gov) {
    switch (gov) {
      case 'Alexandria Governorate':
      case 'الإسكندرية':
        return 'Alexandria';

      case 'Cairo Governorate':
      case 'القاهرة':
        return 'Cairo';

      case 'Giza Governorate':
      case 'الجيزة':
        return 'Giza';

      default:
        return gov ?? '';
    }
  }

  // =========================
  // GET LOCATION
  // =========================
  Future<void> _getLocation() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          locationLoading = false;
          locationError = "Location services are disabled";
        });
        return;
      }

      // Check/request permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            locationLoading = false;
            locationError = "Location permission denied";
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          locationLoading = false;
          locationError = "Location permission permanently denied";
        });
        return;
      }

      // Get position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Geocoding (not available on web, skip it)
      if (!kIsWeb) {
        try {
          List<Placemark> placemarks = await placemarkFromCoordinates(
            position.latitude,
            position.longitude,
          );
          governorate = normalizeGovernorate(placemarks.first.administrativeArea);
        } catch (e) {
          print("Geocoding failed: $e");
          governorate = 'Unknown';
        }
      } else {
        governorate = 'Unknown'; // fallback for web
      }

      print("Governorate = $governorate");

      setState(() {
        lat = position.latitude;
        lng = position.longitude;
        locationLoading = false;
      });
    } catch (e) {
      print("LOCATION ERROR: $e");
      setState(() {
        locationLoading = false;
        locationError = e.toString();
      });
    }
  }// =========================
  // PLACE ORDER
  // =========================
  Future<void> _placeOrder() async {

    final supabase =
        Supabase.instance.client;

    final user =
        supabase.auth.currentUser;

    // -------------------------
    // CHECK USER
    // -------------------------
    if (user == null) {

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content:
          Text("User not logged in"),
        ),
      );

      return;
    }

    // -------------------------
    // CHECK LOCATION
    // -------------------------
    if (lat == null || lng == null) {

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content:
          Text("Location not ready"),
        ),
      );

      return;
    }

    setState(() => loading = true);

    try {

      // =========================
      // GET USER NAME
      // =========================
      final userData = await supabase
          .from('Users')
          .select('name, phone')
          .eq('id', user.id)
          .single();

      // =========================
      // ITEM NAMES
      // =========================
      List<String> itemNames =
      widget.cartItems
          .map(
            (item) =>
            item['name'].toString(),
      )
          .toList();

      print("INSERT START");

      // =========================
      // INSERT ORDER
      // =========================
      print("==============");
      print("Governorate: $governorate");
      print("Lat: $lat");
      print("Lng: $lng");
      print("==============");

      final insertedOrder =
      await supabase
          .from('orders')
          .insert({
        'user_id': user.id,

        'user_name': userData['name'],

        'customer_name': userData['name'],

        'customer_phone': userData['phone'],

        'user_lat': lat,

        'user_lng': lng,

        'governorate': governorate,

        'items': widget.cartItems,

        'item_names': itemNames,

        'total_price': widget.totalPrice,

        'status': 'pending',

        'final_status': 'pending',
      })
          .select()
          .single();

      print("INSERT DONE");

      // =========================
      // ORDER ID
      // =========================
      final orderId =
      insertedOrder['id'];

      // =========================
      // CLEAR CART
      // =========================
      AppState.cart.value = [];

      if (mounted) {

        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              "Order placed successfully 🚀",
            ),
          ),
        );

        // =========================
        // OPEN OFFERS SCREEN
        // =========================
        Navigator.pushReplacement(
          context,

          MaterialPageRoute(
            builder: (_) =>
                OffersScreen(
                  orderId: orderId,
                ),
          ),
        );
      }

    } catch (e) {

      print("ORDER ERROR: $e");

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
        ),
      );
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  // =========================
  // UI
  // =========================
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
          "Checkout",
          style: TextStyle(
            color: isDark
                ? Colors.white
                : const Color(0xFF006400),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,

              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E1E1E)
                    : Colors.white,
                border: Border.all(
                  color: isDark
                      ? Colors.grey.shade800
                      : Colors.grey.shade300,
                ),
                borderRadius:
                BorderRadius.circular(10),
              ),

              child: Text(
                locationLoading
                    ? "Getting location..."
                    : (lat != null)
                    ? "Location ready ✅"
                    : "Location failed ❌: $locationError",
                style: TextStyle(
                  color: isDark
                      ? Colors.white
                      : Colors.black,
                ),
              ),
            ),

            const SizedBox(height: 20),

            Text(
              "Payment Method",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color:
                isDark ? Colors.white : Colors.black,
              ),
            ),

            RadioListTile(
              activeColor: const Color(0xFF006400),
              title: Text(
                "Cash on Delivery",
                style: TextStyle(
                  color: isDark
                      ? Colors.white
                      : Colors.black,
                ),
              ),
              value: "cash",
              groupValue: paymentMethod,
              onChanged: (v) {
                setState(() {
                  paymentMethod = v.toString();
                });
              },
            ),



            const Spacer(),


              Text(
                "Total: ${(widget.totalPrice * 0.9).toStringAsFixed(0)}-${(widget.totalPrice * 1.1).toStringAsFixed(0)} EGP",

              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color:
                isDark ? Colors.white : Colors.black,
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              height: 55,

              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  const Color(0xFF006400),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(10),
                  ),
                ),

                onPressed:
                (loading || locationLoading)
                    ? null
                    : _placeOrder,

                child: loading
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                )
                    : const Text(
                  "Confirm Order",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight:
                    FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}