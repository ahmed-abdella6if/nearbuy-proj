import 'package:aha/app_state.dart';
import 'package:aha/pages/edit_profile.dart';
import 'package:aha/pages/log_in.dart';
import 'package:aha/pages/orders_screen.dart';
import 'package:aha/pages/settings.dart';
import 'package:aha/services/profile_service.dart';
import 'package:aha/utils/ui.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileScreen extends StatelessWidget {
  static const String routeName = 'profile_screen';
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Log out', 'تسجيل الخروج')),
        content: Text(tr('Are you sure you want to log out?', 'هل أنت متأكد أنك تريد تسجيل الخروج؟')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel', 'إلغاء'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Log out', 'تسجيل الخروج')),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final navigator = Navigator.of(context, rootNavigator: true);
    ScaffoldMessenger.of(context).clearSnackBars();
    await Supabase.instance.client.auth.signOut();
    AppState.clearSession();
    navigator.pushNamedAndRemoveUntil(LoginScreen.routeName, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: Text(tr('My Account', 'حسابي'))),
      body: ValueListenableBuilder<Map<String, dynamic>?>(
        valueListenable: AppState.profile,
        builder: (context, profile, _) {
          final name = (profile?['name'] ?? '').toString();
          final email = (profile?['email'] ?? Supabase.instance.client.auth.currentUser?.email ?? '').toString();
          final avatar = profile?['avatar_url'] as String?;

          return RefreshIndicator(
            onRefresh: () => ProfileService.load().catchError((_) => null),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
              children: [
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pushNamed(context, EditProfileScreen.routeName),
                    child: Stack(
                      children: [
                        UserAvatar(url: avatar, name: name, radius: 56),
                        PositionedDirectional(
                          end: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 17,
                            backgroundColor: primary,
                            child: const Icon(Icons.camera_alt, size: 17, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  name.isEmpty ? tr('Welcome!', 'أهلاً بك!') : name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                if (email.isNotEmpty)
                  Text(email, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 28),
                _tile(context, Icons.receipt_long_outlined, tr('My Orders', 'طلباتي'),
                    () => Navigator.pushNamed(context, OrdersScreen.routeName)),
                _tile(context, Icons.edit_outlined, tr('Edit Profile', 'تعديل الحساب'),
                    () => Navigator.pushNamed(context, EditProfileScreen.routeName)),
                _tile(context, Icons.settings_outlined, tr('Settings', 'الإعدادات'),
                    () => Navigator.pushNamed(context, SettingsScreen.routeName)),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.logout),
                  label: Text(tr('Log out', 'تسجيل الخروج'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () => _logout(context),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title, VoidCallback onTap) {
    final primary = Theme.of(context).colorScheme.primary;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: primary.withValues(alpha: 0.12),
          child: Icon(icon, color: primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// The customer's photo, or their first letter when there is no photo.
class UserAvatar extends StatelessWidget {
  final String? url;
  final String name;
  final double radius;

  const UserAvatar({super.key, required this.url, required this.name, this.radius = 50});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final initial = name.trim().isEmpty ? null : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: primary.withValues(alpha: 0.15),
      foregroundImage: url == null || url!.isEmpty ? null : NetworkImage(url!),
      child: initial == null
          ? Icon(Icons.person, size: radius, color: primary)
          : Text(initial, style: TextStyle(fontSize: radius * 0.8, color: primary, fontWeight: FontWeight.bold)),
    );
  }
}
