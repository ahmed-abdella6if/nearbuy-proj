import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aha/app_state.dart';

/// Picks the English or Arabic text for the current app language.
String tr(String en, String ar) => AppState.language.value == 'ar' ? ar : en;

/// Formats a price without float noise: 1297.9499999 -> "1,297.95 EGP".
String formatEgp(num? value) {
  final v = (value ?? 0).toDouble();
  final fixed = v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return '${parts.length > 1 ? '$whole.${parts[1]}' : whole} ${tr('EGP', 'ج.م')}';
}

/// Estimated price range shown before supermarkets send real prices.
String priceRange(num price) => '${formatEgp(price - 2 < 0 ? 0 : price - 2)} – ${formatEgp(price + 2)}';

num toNum(dynamic v) => v is num ? v : num.tryParse(v?.toString() ?? '') ?? 0;

/// Turns Supabase / network errors into short messages people understand.
String friendlyError(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (e.code == 'over_email_send_rate_limit' || e.statusCode == '429') {
      return tr('Too many attempts. Please wait a minute and try again.',
          'محاولات كثيرة. انتظر دقيقة وحاول مرة أخرى.');
    }
    if (m.contains('already registered') || e.code == 'user_already_exists') {
      return tr('This email is already registered. Please log in.',
          'هذا البريد مسجل بالفعل. من فضلك سجل الدخول.');
    }
    if (m.contains('invalid login credentials')) {
      return tr('Wrong email or password.', 'البريد أو كلمة المرور غير صحيحة.');
    }
    if (m.contains('email not confirmed')) {
      return tr('Please confirm your email first (check your inbox).',
          'من فضلك أكد بريدك الإلكتروني أولاً.');
    }
    if (m.contains('password')) {
      return tr('Password must be at least 6 characters.',
          'كلمة المرور يجب ألا تقل عن 6 أحرف.');
    }
    return e.message;
  }
  final s = e.toString().toLowerCase();
  if (s.contains('socketexception') || s.contains('failed host lookup') || s.contains('network')) {
    return tr('No internet connection. Please try again.', 'لا يوجد اتصال بالإنترنت. حاول مرة أخرى.');
  }
  return tr('Something went wrong. Please try again.', 'حدث خطأ. حاول مرة أخرى.');
}

void showMessage(BuildContext context, String text, {bool error = false, SnackBarAction? action}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: error ? Colors.red.shade700 : null,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
      persist: false, // otherwise a message with a button never closes
      action: action,
    ),
  );
}

/// Adds a product to the cart and confirms it with a "View cart" shortcut.
void addToCartWithMessage(BuildContext context, Map<String, dynamic> product) {
  AppState.addToCart(product);
  showMessage(
    context,
    tr('${product['name']} added to cart', 'تمت إضافة ${product['name']} إلى السلة'),
    action: SnackBarAction(
      label: tr('VIEW CART', 'عرض السلة'),
      textColor: Colors.lightGreenAccent,
      onPressed: () {
        Navigator.of(context).popUntil((r) => r.isFirst);
        AppState.tabIndex.value = 2;
      },
    ),
  );
}

/// Network image with a placeholder while loading and an icon if it fails.
class NetImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;

  const NetImage(this.url, {super.key, this.fit = BoxFit.cover, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: Colors.grey.withValues(alpha: 0.12),
      child: const Icon(Icons.image_outlined, color: Colors.grey),
    );
    if (url == null || url!.isEmpty) return placeholder;
    return Image.network(
      url!,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: (_, __, ___) => placeholder,
      loadingBuilder: (_, child, progress) => progress == null ? child : placeholder,
    );
  }
}

/// Friendly empty state: icon, message and an optional button.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({super.key, required this.icon, required this.message, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: primary.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17)),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Reads a list column that may arrive as a real list or as JSON text.
List<dynamic> asList(dynamic raw) {
  if (raw is List) return raw;
  if (raw is String && raw.trim().startsWith('[')) {
    try {
      final v = jsonDecode(raw);
      if (v is List) return v;
    } catch (_) {}
  }
  return const [];
}
