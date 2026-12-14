import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aha/app_state.dart';
import 'package:aha/data/meals.dart';
import 'package:aha/services/meal_classifier.dart';
import 'package:aha/utils/ui.dart';

/// Represents one ingredient detected by the AI model, together with the
/// matching product (if any) found in Supabase.
class DetectedIngredient {
  final String name; // ingredient name shown to the user
  final String search; // text searched in the Products table
  Map<String, dynamic>? product; // matched row from "Products" table (null if not found)
  bool isSearching; // true while the Supabase lookup is running
  bool addedToCart;

  DetectedIngredient({
    required this.name,
    required this.search,
    this.product,
    this.isSearching = true,
    this.addedToCart = false,
  });

  bool get isFound => product != null;
}

class AiScreen extends StatefulWidget {
  static const String routeName = 'AI_screen';

  const AiScreen({super.key});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final ImagePicker _picker = ImagePicker();
  final SupabaseClient _supabase = Supabase.instance.client;

  XFile? selectedImage;
  bool isLoading = false;
  String? errorMessage;

  List<DetectedIngredient> detectedIngredients = [];
  Meal? detectedMeal;
  double mealConfidence = 0;

  /// Below this the model is guessing, so we ask for a clearer photo.
  static const double _minConfidence = 0.7;

  Future<void> pickImage() async {
    try {
      // Resize big photos so decoding on the phone stays fast.
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          selectedImage = image;
          detectedIngredients = [];
          detectedMeal = null;
          errorMessage = null;
        });
      }
    } catch (e) {
      _showMessage('Error selecting image: $e');
    }
  }

  Future<void> analyzeImage() async {
    if (selectedImage == null) {
      _showMessage('Please select an image first');
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      detectedIngredients = [];
      detectedMeal = null;
    });

    try {
      // Run the 10-meal model on the phone (assets/models/meals.tflite).
      final classifier = await MealClassifier.load();
      final bytes = await selectedImage!.readAsBytes();
      final best = classifier.classify(bytes).first;
      final meal = meals[best.key];

      if (meal == null || best.confidence < _minConfidence) {
        setState(() {
          errorMessage = "Couldn't recognize the meal. Try a clearer photo of one of: "
              '${meals.values.map((m) => m.english).join(', ')}.';
          isLoading = false;
        });
        return;
      }

      setState(() {
        detectedMeal = meal;
        mealConfidence = best.confidence;
        detectedIngredients = meal.ingredients
            .map((i) => DetectedIngredient(name: i.name, search: i.search))
            .toList();
        isLoading = false;
      });

      // Kick off a Supabase search for every ingredient in parallel.
      for (final ingredient in detectedIngredients) {
        _searchIngredientInSupabase(ingredient);
      }
    } catch (e) {
      setState(() {
        errorMessage = 'Error: $e';
        isLoading = false;
      });
    }
  }

  /// Searches the Supabase "Products" table for a product whose Arabic or
  /// English name or tags partially match [ingredient.search].
  Future<void> _searchIngredientInSupabase(DetectedIngredient ingredient) async {
    try {
      final response = await _supabase
          .from('Products')
          .select()
          .or(
        'EnglishProductName.ilike.%${ingredient.search}%,'
            'ArabicPrtoductName.ilike.%${ingredient.search}%,'
            'tags.ilike.%${ingredient.search}%',
      )
          .limit(1);

      final results = response as List;

      if (!mounted) return;

      setState(() {
        ingredient.isSearching = false;
        ingredient.product = results.isNotEmpty
            ? Map<String, dynamic>.from(results.first as Map)
            : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        ingredient.isSearching = false;
        ingredient.product = null;
      });
    }
  }

  void _addIngredientToCart(DetectedIngredient ingredient) {
    final product = ingredient.product;
    if (product == null) return;

    addToCartWithMessage(context, {
      'id': product['id'].toString(),
      'name': (AppState.language.value == 'ar' && (product['ArabicPrtoductName'] ?? '').toString().isNotEmpty
              ? product['ArabicPrtoductName']
              : product['EnglishProductName'] ?? ingredient.name)
          .toString(),
      'price': toNum(product['price']).toDouble(),
      'photoUrl': product['image'] ?? '',
    });
    setState(() => ingredient.addedToCart = true);
  }

  void _addAllToCart() {
    final toAdd = detectedIngredients.where((i) => i.isFound && !i.addedToCart).toList();
    for (final i in toAdd) {
      final p = i.product!;
      AppState.addToCart({
        'id': p['id'].toString(),
        'name': (p['EnglishProductName'] ?? i.name).toString(),
        'price': toNum(p['price']).toDouble(),
        'photoUrl': p['image'] ?? '',
      });
      i.addedToCart = true;
    }
    setState(() {});
    showMessage(
      context,
      tr('${toAdd.length} items added to cart', 'تمت إضافة ${toAdd.length} منتجات إلى السلة'),
      action: SnackBarAction(
        label: tr('VIEW CART', 'عرض السلة'),
        textColor: Colors.lightGreenAccent,
        onPressed: _goToCart,
      ),
    );
  }

  void _goToCart() => AppState.tabIndex.value = 2;

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Widget _buildImagePreview() {
    if (selectedImage == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_a_photo_outlined, size: 48, color: Colors.grey),
            SizedBox(height: 8),
            Text('Tap to choose a meal photo', style: TextStyle(fontSize: 16)),
          ],
        ),
      );
    }

    if (kIsWeb) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          selectedImage!.path,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(selectedImage!.path),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      ),
    );
  }

  Widget _buildStatusCircle(DetectedIngredient ingredient) {
    if (ingredient.isSearching) {
      return const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    final found = ingredient.isFound;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: found ? Colors.green : Colors.red,
      ),
      child: Icon(
        found ? Icons.check : Icons.close,
        size: 14,
        color: Colors.white,
      ),
    );
  }

  Widget _buildIngredientTile(DetectedIngredient ingredient) {
    final product = ingredient.product;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: _buildStatusCircle(ingredient),
        title: Text(
          product != null
              ? (product['EnglishProductName'] ?? ingredient.name).toString()
              : ingredient.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: ingredient.isSearching
            ? Text(tr('Searching products...', 'جاري البحث...'))
            : (product != null
            ? Text(
          priceRange(toNum(product['price'])),
        )
            : Text(tr('Not available yet', 'غير متوفر حالياً'))),
        trailing: (!ingredient.isSearching && product != null)
            ? ElevatedButton(
          onPressed:
          ingredient.addedToCart ? null : () => _addIngredientToCart(ingredient),
          child: Text(ingredient.addedToCart ? tr('Added', 'تمت الإضافة') : tr('Add', 'أضف')),
        )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final foundCount = detectedIngredients.where((i) => i.isFound).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Meal Detection'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart),
            tooltip: tr('Go to cart', 'اذهب للسلة'),
            onPressed: _goToCart,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            GestureDetector(
              onTap: pickImage,
              child: Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.grey,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _buildImagePreview(),
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : analyzeImage,
                child: isLoading
                    ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : Text(tr('Find ingredients', 'اعرف المكونات')),
              ),
            ),

            const SizedBox(height: 16),

            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),

            if (detectedMeal != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.restaurant, color: Colors.green),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${detectedMeal!.english} · ${detectedMeal!.arabic}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Text('${(mealConfidence * 100).round()}% sure'),
                  ],
                ),
              ),

            if (detectedIngredients.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      tr('Found $foundCount of ${detectedIngredients.length}', 'تم العثور على $foundCount من ${detectedIngredients.length}'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (detectedIngredients.any((i) => i.isFound && !i.addedToCart))
                      FilledButton.icon(
                        onPressed: _addAllToCart,
                        icon: const Icon(Icons.add_shopping_cart, size: 18),
                        label: Text(tr('Add all', 'أضف الكل')),
                      )
                    else
                      TextButton.icon(
                        onPressed: _goToCart,
                        icon: const Icon(Icons.shopping_cart),
                        label: Text(tr('Go to cart', 'اذهب للسلة')),
                      ),
                  ],
                ),
              ),

            if (detectedIngredients.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: detectedIngredients.length,
                  itemBuilder: (context, index) =>
                      _buildIngredientTile(detectedIngredients[index]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}