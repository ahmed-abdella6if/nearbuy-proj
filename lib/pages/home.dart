import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aha/app_state.dart';

class Product {
  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String category;
  bool isFavorite;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.category,
    this.isFavorite = false,
  });

  factory Product.fromMap(Map<String, dynamic> map, String lang) {
    return Product(
      id: map['id'],
      name: lang == 'ar'
          ? map['ArabicPrtoductName'] ?? ''
          : map['EnglishProductName'] ?? '',
      category: lang == 'ar'
          ? map['ArabicCategory'] ?? 'الكل'
          : map['EnglishCategory'] ?? 'All',
      price: (map['price'] as num).toDouble(),
      imageUrl: map['image'] ?? '',
    );
  }
}

class HomeScreen extends StatefulWidget {
  static const routeName = 'home_screen';
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Product> products = [];
  List<String> categories = [];
  List<Map<String, dynamic>> liveOffers = []; // 🔥 REALTIME

  bool isLoading = true;
  String searchQuery = '';
  bool showSearch = false;

  Map<String, bool> hoverStates = {};

  @override
  void initState() {
    super.initState();
    fetchProducts();
    _listenToOffers(); // 🔥 realtime start
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // -----------------------------
  // 🔥 REALTIME OFFERS
  // -----------------------------
  void _listenToOffers() {
    Supabase.instance.client
        .channel('offers-live')
        .onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: 'order_responses',
      callback: (payload) {
        setState(() {
          liveOffers.insert(0, payload.newRecord);
        });

        print("🔥 NEW OFFER: ${payload.newRecord}");
      },
    )
        .subscribe();
  }

  // -----------------------------
  // FETCH PRODUCTS
  // -----------------------------
  Future<void> fetchProducts() async {
    try {
      final lang = AppState.language.value;

      final data = await Supabase.instance.client
          .from('Products')
          .select();

      final loadedProducts =
      (data as List).map((e) => Product.fromMap(e, lang)).toList();

      final cats = <String>{};
      cats.add(lang == 'ar' ? 'الكل' : 'All');

      for (var p in loadedProducts) {
        cats.add(p.category);
      }

      setState(() {
        products = loadedProducts;
        categories = cats.toList();
        _tabController =
            TabController(length: categories.length, vsync: this);
        isLoading = false;
      });
    } catch (e) {
      debugPrint('❌ Error: $e');
      setState(() => isLoading = false);
    }
  }

  List<Product> getProductsByCategory(String category) {
    final all = AppState.language.value == 'ar' ? 'الكل' : 'All';

    var filtered = category == all
        ? products
        : products.where((p) => p.category == category).toList();

    if (searchQuery.isNotEmpty) {
      filtered = filtered
          .where((p) =>
          p.name.toLowerCase().contains(searchQuery.toLowerCase()))
          .toList();
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ValueListenableBuilder<String>(
      valueListenable: AppState.language,
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: !showSearch
                ? const Text('Near Buy')
                : TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search...',
              ),
              onChanged: (value) =>
                  setState(() => searchQuery = value),
            ),
            actions: [
              IconButton(
                onPressed: () {
                  setState(() {
                    showSearch = !showSearch;
                    if (!showSearch) searchQuery = '';
                  });
                },
                icon: Icon(showSearch ? Icons.close : Icons.search),
              )
            ],
            bottom: isLoading
                ? null
                : TabBar(
              controller: _tabController,
              isScrollable: true,
              indicatorColor: Colors.white,

              // selected tab text color
              labelColor: Colors.white,

              // unselected tab text color
              unselectedLabelColor: Colors.white70,

              tabs: categories.map((c) => Tab(text: c)).toList(),
            ),
          ),

          // -----------------------------
          // BODY
          // -----------------------------
          body: isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
            children: [
              // 🔥 LIVE OFFERS BANNER
              if (liveOffers.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "🔥 New Offer: ${liveOffers.first['total_price']} EGP",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),

              // PRODUCTS GRID
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: categories.map((category) {
                    final filtered =
                    getProductsByCategory(category);

                    if (filtered.isEmpty) {
                      return const Center(
                          child: Text("No products"));
                    }

                    return ValueListenableBuilder<
                        List<Map<String, dynamic>>>(
                      valueListenable: AppState.cart,
                      builder: (context, cart, _) {
                        return GridView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: filtered.length,
                          gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.65,
                          ),
                          itemBuilder: (context, index) {
                            final product = filtered[index];

                            final cartIndex = cart.indexWhere(
                                    (item) =>
                                item['id'] == product.id);

                            final inCart = cartIndex != -1;
                            final quantity = inCart
                                ? cart[cartIndex]['quantity']
                                : 0;

                            return Card(
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Image.network(
                                      product.imageUrl,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(left: 8, top: 8),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(product.name),
                                    ),
                                  ),
                                  Text(
                                    "${product.price - 2}-${product.price + 2} EGP",
                                  ),

                                  inCart
                                      ? Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment
                                        .spaceBetween,
                                    children: [
                                      IconButton(
                                        icon:
                                        const Icon(Icons.remove),
                                        onPressed: () {
                                          AppState.updateQuantity(
                                              cartIndex,
                                              quantity - 1);
                                        },
                                      ),
                                      Text('$quantity'),
                                      IconButton(
                                        icon:
                                        const Icon(Icons.add),
                                        onPressed: () {
                                          AppState.updateQuantity(
                                              cartIndex,
                                              quantity + 1);
                                        },
                                      ),
                                    ],
                                  )
                                      : IconButton(
                                    icon: const Icon(
                                        Icons.shopping_cart),
                                    onPressed: () {
                                      AppState.addToCart({
                                        'id': product.id,
                                        'name': product.name,
                                        'price': product.price,
                                        'photoUrl':
                                        product.imageUrl,
                                        'category':
                                        product.category,
                                        'quantity': 1,
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}