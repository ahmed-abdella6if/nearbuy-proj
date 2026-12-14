import 'package:aha/app_state.dart';
import 'package:aha/pages/orders_screen.dart';
import 'package:aha/pages/edit_profile.dart';
import 'package:aha/pages/log_in.dart';
import 'package:aha/pages/register.dart';
import 'package:aha/pages/settings.dart';
import 'package:aha/roote.dart';
import 'package:aha/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppState.load(); // ⭐ IMPORTANT

  await Supabase.initialize(
    url: 'https://tutziwqtgjmvyfxbylus.supabase.co',
    anonKey:
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InR1dHppd3F0Z2ptdnlmeGJ5bHVzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjE2MDAyNjMsImV4cCI6MjA3NzE3NjI2M30.ylfDpcWlDDt3G6Q7IA3cDKKYfezGiDHqWzFiP0irnpU',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppState.isDarkMode,
      builder: (context, isDark, _) => ValueListenableBuilder<String>(
        valueListenable: AppState.language,
        builder: (context, lang, _) {
        return MaterialApp(
          title: 'NearBuy',
          debugShowCheckedModeBanner: false,
          // Arabic reads right-to-left.
          builder: (context, child) => Directionality(
            textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: child!,
          ),

          //  THEMES
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,

          //  ROOT
          home: const RootScreen(),

          //  ROUTES
          routes: {
            OrdersScreen.routeName: (_) => const OrdersScreen(),
            EditProfileScreen.routeName: (_) => const EditProfileScreen(),
            SettingsScreen.routeName: (_) => const SettingsScreen(),
            LoginScreen.routeName: (_) => const LoginScreen(),
            RegisterScreen.routeName: (_) => const RegisterScreen(),
            RootScreen.routeName: (_) => const RootScreen(),

          },
        );
        },
      ),
    );
  }
}
