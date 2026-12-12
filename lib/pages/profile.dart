import 'package:aha/app_state.dart';
import 'package:aha/pages/orders_screen.dart';
import 'package:aha/pages/settings.dart';
import 'package:aha/pages/edit_profile.dart';
import 'package:aha/pages/log_in.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileScreen extends StatelessWidget {
  static const String routeName = 'profile_screen';
  const ProfileScreen({super.key});

  Future<void> _showLogoutDialog(BuildContext context) async {
    final isDark = AppState.isDarkMode.value;
    final lang = AppState.language.value;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  lang == 'en' ? 'Log out' : 'تسجيل الخروج',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                // Message
                Text(
                  lang == 'en'
                      ? 'Are you sure you want to log out?'
                      : 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
                  style: TextStyle(
                    fontSize: 15,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
                const SizedBox(height: 24),
                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        lang == 'en' ? 'Cancel' : 'إلغاء',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await Supabase.instance.client.auth.signOut();
                        Navigator.pushReplacementNamed(
                          context,
                          LoginScreen.routeName,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        lang == 'en' ? 'Log out' : 'تسجيل الخروج',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final name = user?.userMetadata?['name'] ?? 'User';

    return ValueListenableBuilder(
      valueListenable: AppState.isDarkMode,
      builder: (context, bool isDark, _) {
        return ValueListenableBuilder(
          valueListenable: AppState.language,
          builder: (context, String lang, _) {
            return Scaffold(
              backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
              appBar: AppBar(
                backgroundColor:
                isDark ? const Color(0xFF1E1E1E) : Colors.white,
                elevation: 0,
                title: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    lang == 'en' ? 'Near Buy' : 'Near Buy',
                    style: TextStyle(
                      color:
                      isDark ? Colors.white : const Color(0xFF006400),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              body: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 30),
                    CircleAvatar(
                      radius: 80,
                      backgroundImage:
                      const AssetImage('assets/images/user.png'),
                      backgroundColor:
                      isDark ? Colors.grey[800] : Colors.grey[200],
                    ),
                    const SizedBox(height: 15),
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 40),
                    _ProfileButton(
                      title: lang == 'en' ? 'My Orders' : 'طلباتي',
                      icon: Icons.shopping_bag_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, OrdersScreen.routeName),
                    ),
                    const SizedBox(height: 15),
                    _ProfileButton(
                      title: lang == 'en' ? 'Edit Profile' : 'تعديل الحساب',
                      icon: Icons.edit_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, EditProfileScreen.routeName),
                    ),
                    const SizedBox(height: 15),
                    _ProfileButton(
                      title: lang == 'en' ? 'Settings' : 'الإعدادات',
                      icon: Icons.settings_outlined,
                      onTap: () =>
                          Navigator.pushNamed(context, SettingsScreen.routeName),
                    ),
                    const SizedBox(height: 15),
                    _ProfileButton(
                      title: lang == 'en' ? 'Logout' : 'تسجيل الخروج',
                      icon: Icons.logout,
                      isLogout: true,
                      onTap: () {
                        _showLogoutDialog(context);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ProfileButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool isLogout;

  const _ProfileButton({
    required this.title,
    required this.icon,
    required this.onTap,
    this.isLogout = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(
          icon,
          color: isLogout ? Colors.red : colors.onPrimary,
        ),
        label: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isLogout ? Colors.red : colors.onPrimary,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: isLogout ? Colors.transparent : colors.primary,
          side: isLogout ? const BorderSide(color: Colors.red) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
