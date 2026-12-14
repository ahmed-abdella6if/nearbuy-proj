import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState {
  static String? supermarketId;
  static String? role;

  static ValueNotifier<bool> isDarkMode = ValueNotifier(false);
  static ValueNotifier<String> language = ValueNotifier('en');
  static ValueNotifier<bool> notificationsEnabled = ValueNotifier(true);

  static ValueNotifier<List<Map<String, dynamic>>> cart = ValueNotifier([]);

  /// Selected bottom tab (0 Home, 1 AI, 2 Cart, 3 Profile).
  static ValueNotifier<int> tabIndex = ValueNotifier(0);

  /// Logged-in customer's profile, shared by Profile and Edit Profile.
  static ValueNotifier<Map<String, dynamic>?> profile = ValueNotifier(null);

  static int get cartCount =>
      cart.value.fold<int>(0, (sum, item) => sum + ((item['quantity'] ?? 1) as int));

  static void toggleDarkMode() {
    isDarkMode.value = !isDarkMode.value;
    _saveBool('darkMode', isDarkMode.value);
  }

  static void toggleLanguage() {
    language.value = language.value == 'en' ? 'ar' : 'en';
    _saveString('language', language.value);
  }

  static void toggleNotifications() {
    notificationsEnabled.value = !notificationsEnabled.value;
    _saveBool('notifications', notificationsEnabled.value);
  }

  static void addToCart(Map<String, dynamic> product) {
    final existingIndex =
    cart.value.indexWhere((item) => item['id'] == product['id']);
    final newList = List<Map<String, dynamic>>.from(cart.value);
    if (existingIndex >= 0) {
      newList[existingIndex] = {
        ...newList[existingIndex],
        'quantity': newList[existingIndex]['quantity'] + 1
      };
    } else {
      newList.add({...product, 'quantity': 1});
    }
    cart.value = newList;
  }

  static void removeFromCart(int index) {
    final newList = List<Map<String, dynamic>>.from(cart.value);
    newList.removeAt(index);
    cart.value = newList;
  }

  /// Sets an item's quantity; 0 or less removes it from the cart.
  static void updateQuantity(int index, int quantity) {
    final newList = List<Map<String, dynamic>>.from(cart.value);
    if (quantity <= 0) {
      newList.removeAt(index);
    } else {
      newList[index] = {...newList[index], 'quantity': quantity};
    }
    cart.value = newList;
  }

  static void clearSession() {
    cart.value = [];
    profile.value = null;
    tabIndex.value = 0;
  }

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    isDarkMode.value = prefs.getBool('darkMode') ?? false;
    language.value = prefs.getString('language') ?? 'en';
    notificationsEnabled.value = prefs.getBool('notifications') ?? true;
  }

  static void _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  static void _saveString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }
}
