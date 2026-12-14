import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aha/app_state.dart';
import 'package:aha/utils/ui.dart';

class Product {
  final String id;
  final String name;
  final double price;
  final String imageUrl;
  final String category;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.imageUrl,
    required this.category,
  });

  factory Product.fromMap(Map<String, dynamic> map, String lang) {
    final en = (map['EnglishProductName'] ?? '').toString();
    final ar = (map['ArabicPrtoductName'] ?? '').toString();
    return Product(
      id: map['id'].toString(),
      name: lang == 'ar' && ar.isNotEmpty ? ar : en,
      category: lang == 'ar'
          ? (map['ArabicCategory'] ?? 'أخرى').toString()
          : (map['EnglishCategory'] ?? 'Other').toString(),
      price: toNum(map['price']).toDouble(),
      imageUrl: (map['image'] ?? '').toString(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  static const routeName = 'home_screen';
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String? _error;
  String _search = '';
  bool _showSearch = false;
  String? _category; // null = all

  @override
  void initState() {
    super.initState();
    _fetch();
    AppState.language.addListener(_onLanguage);
  }

  @override
  void dispose() {
    AppState.language.removeListener(_onLanguage);
    super.dispose();
  }

  void _onLanguage() => setState(() => _category = null);

  Future<void> _fetch() async {
    setState(() {
      _loading = _rows.isEmpty;
      _error = null;
    });
    try {
      final data = await Supabase.instance.client.from('Products').select();
      if (!mounted) return;
      setState(() {
        _rows = List<Map<String, dynamic>>.from(data);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppState.language.value;
    final products = _rows.map((r) => Product.fromMap(r, lang)).toList();
    final categories = products.map((p) => p.category).toSet().toList()..sort();
    final q = _search.trim().toLowerCase();
    final visible = products
        .where((p) => _category == null || p.category == _category)
        .where((p) => q.isEmpty || p.name.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: _showSearch
            ? TextField(
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  hintText: tr('Search products...', 'ابحث عن منتج...'),
                  hintStyle: const TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _search = v),
              )
            : const Text('NearBuy', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: _showSearch ? tr('Close search', 'إغلاق البحث') : tr('Search', 'بحث'),
            icon: Icon(_showSearch ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _showSearch = !_showSearch;
              if (!_showSearch) _search = '';
            }),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _rows.isEmpty
              ? EmptyState(
                  icon: Icons.wifi_off,
                  message: _error!,
                  actionLabel: tr('Try again', 'حاول مرة أخرى'),
                  onAction: _fetch,
                )
              : Column(
                  children: [
                    SizedBox(
                      height: 56,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        children: [
                          _chip(tr('All', 'الكل'), _category == null, () => setState(() => _category = null)),
                          for (final c in categories)
                            _chip(c, _category == c, () => setState(() => _category = c)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _fetch,
                        child: visible.isEmpty
                            ? ListView(children: [
                                const SizedBox(height: 80),
                                EmptyState(
                                  icon: Icons.search_off,
                                  message: tr('No products found', 'لا توجد منتجات'),
                                ),
                              ])
                            : ValueListenableBuilder<List<Map<String, dynamic>>>(
                                valueListenable: AppState.cart,
                                builder: (context, cart, _) => GridView.builder(
                                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                                  itemCount: visible.length,
                                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 220,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 0.62,
                                  ),
                                  itemBuilder: (context, i) => _productCard(visible[i], cart),
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
      );

  Widget _productCard(Product p, List<Map<String, dynamic>> cart) {
    final primary = Theme.of(context).colorScheme.primary;
    final cartIndex = cart.indexWhere((item) => item['id'] == p.id);
    final quantity = cartIndex >= 0 ? cart[cartIndex]['quantity'] as int : 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: NetImage(p.imageUrl, fit: BoxFit.contain),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
            child: Text(
              p.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, height: 1.2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
            child: Text(
              priceRange(p.price),
              style: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 12.5),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: quantity == 0
                ? FilledButton.icon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.add_shopping_cart, size: 18),
                    label: Text(tr('Add', 'أضف')),
                    onPressed: () => addToCartWithMessage(context, {
                      'id': p.id,
                      'name': p.name,
                      'price': p.price,
                      'photoUrl': p.imageUrl,
                      'category': p.category,
                    }),
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: tr('Remove one', 'إزالة واحد'),
                          icon: Icon(quantity == 1 ? Icons.delete_outline : Icons.remove, color: primary),
                          onPressed: () => AppState.updateQuantity(cartIndex, quantity - 1),
                        ),
                        Text('$quantity', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: tr('Add one', 'إضافة واحد'),
                          icon: Icon(Icons.add, color: primary),
                          onPressed: () => AppState.updateQuantity(cartIndex, quantity + 1),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
