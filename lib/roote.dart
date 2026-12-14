import 'package:aha/app_state.dart';
import 'package:aha/pages/ai.dart';
import 'package:aha/pages/cart.dart';
import 'package:aha/pages/home.dart';
import 'package:aha/pages/log_in.dart';
import 'package:aha/pages/offers_screen.dart';
import 'package:aha/pages/profile.dart';
import 'package:aha/services/profile_service.dart';
import 'package:aha/utils/ui.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RootScreen extends StatefulWidget {
  static const String routeName = 'root_screen';

  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  RealtimeChannel? _offersChannel;

  final screens = const [
    HomeScreen(),
    AiScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    if (Supabase.instance.client.auth.currentSession != null) {
      ProfileService.load().catchError((_) => null);
      _listenForOffers();
    }
  }

  @override
  void dispose() {
    _offersChannel?.unsubscribe();
    super.dispose();
  }

  /// Tells the customer when a supermarket sends an offer on one of their orders
  /// (the database only lets them see offers on their own orders).
  void _listenForOffers() {
    _offersChannel = Supabase.instance.client
        .channel('my-offers')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'order_responses',
          callback: (payload) {
            if (!mounted || !AppState.notificationsEnabled.value) return;
            final offer = payload.newRecord;
            final orderId = offer['order_id']?.toString();
            showMessage(
              context,
              tr('New offer: ${formatEgp(toNum(offer['total_price']))}',
                  'عرض جديد: ${formatEgp(toNum(offer['total_price']))}'),
              action: orderId == null
                  ? null
                  : SnackBarAction(
                      label: tr('VIEW', 'عرض'),
                      textColor: Colors.lightGreenAccent,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => OffersScreen(orderId: orderId)),
                      ),
                    ),
            );
          },
        )
        .subscribe();
  }

  @override
  Widget build(BuildContext context) {
    if (Supabase.instance.client.auth.currentSession == null) {
      return const LoginScreen();
    }

    return ValueListenableBuilder<String>(
      valueListenable: AppState.language,
      builder: (context, lang, _) => ValueListenableBuilder<int>(
        valueListenable: AppState.tabIndex,
        builder: (context, index, _) => Scaffold(
          body: IndexedStack(key: ValueKey(lang), index: index, children: screens),
          bottomNavigationBar: ValueListenableBuilder<List<Map<String, dynamic>>>(
            valueListenable: AppState.cart,
            builder: (context, cart, _) {
              final count = AppState.cartCount;
              return NavigationBar(
                selectedIndex: index,
                onDestinationSelected: (i) => AppState.tabIndex.value = i,
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.storefront_outlined),
                    selectedIcon: const Icon(Icons.storefront),
                    label: tr('Home', 'الرئيسية'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.restaurant_menu_outlined),
                    selectedIcon: const Icon(Icons.restaurant_menu),
                    label: tr('AI Meals', 'الوجبات'),
                  ),
                  NavigationDestination(
                    icon: Badge(
                      isLabelVisible: count > 0,
                      label: Text('$count'),
                      child: const Icon(Icons.shopping_cart_outlined),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: count > 0,
                      label: Text('$count'),
                      child: const Icon(Icons.shopping_cart),
                    ),
                    label: tr('Cart', 'السلة'),
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.person_outline),
                    selectedIcon: const Icon(Icons.person),
                    label: tr('Profile', 'حسابي'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
