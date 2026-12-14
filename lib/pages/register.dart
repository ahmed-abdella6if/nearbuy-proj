import 'package:aha/app_state.dart';
import 'package:aha/pages/log_in.dart';
import 'package:aha/utils/ui.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aha/widgets/auth_input.dart';

// 📍 LOCATION PACKAGES
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class RegisterScreen extends StatefulWidget {
  static const String routeName = 'register_screen';
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  final supabase = Supabase.instance.client;

  // 📍 GET LOCATION FROM GPS
  Future<String> _getLocation() async {
    try {
      return await _readLocation().timeout(const Duration(seconds: 15));
    } catch (_) {
      return ''; // location is optional at sign-up
    }
  }

  Future<String> _readLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return '';

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return '';
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    List<Placemark> placemarks =
    await placemarkFromCoordinates(position.latitude, position.longitude);

    final place = placemarks.first;

    return "${place.street ?? ''}, ${place.locality ?? ''}, ${place.country ?? ''}";
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final location = await _getLocation();

      final res = await supabase.auth.signUp(
        email: emailController.text.trim(),
        password: passwordController.text,
        // A database trigger copies these into the Users table.
        data: {
          'name': nameController.text.trim(),
          'phone': phoneController.text.trim(),
          'address': addressController.text.trim(),
          'location': location,
          'preferred_language': AppState.language.value,
        },
      );
      final user = res.user;
      if (user == null) throw Exception('Signup failed');

      // Supabase returns a user with no identities when the email is taken.
      if (user.identities != null && user.identities!.isEmpty) {
        throw const AuthException('User already registered', code: 'user_already_exists');
      }

      // If already logged in (no email confirmation), make sure the row is complete.
      if (res.session != null) {
        await supabase.from('Users').upsert({
          'id': user.id,
          'name': nameController.text.trim(),
          'email': emailController.text.trim(),
          'phone': phoneController.text.trim(),
          'address': addressController.text.trim(),
          'location': location,
          'preferred_language': AppState.language.value,
          'role': 'customer',
        });
        await supabase.auth.signOut();
      }

      if (!mounted) return;
      showMessage(
        context,
        res.session != null
            ? tr('Account created! Please log in.', 'تم إنشاء الحساب! سجل الدخول الآن.')
            : tr('Account created! Check your email to confirm it, then log in.',
                'تم إنشاء الحساب! أكد بريدك الإلكتروني ثم سجل الدخول.'),
      );
      Navigator.pushReplacementNamed(context, LoginScreen.routeName);
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppState.isDarkMode,
      builder: (context, isDark, _) {
        return ValueListenableBuilder<String>(
          valueListenable: AppState.language,
          builder: (context, lang, _) {
            final primary =
            Theme.of(context).colorScheme.primary;
            final bg =
            isDark ? const Color(0xFF121212) : Colors.white;

            return Scaffold(
              backgroundColor: bg,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                iconTheme: IconThemeData(color: primary),
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Image.asset('assets/images/logo.png', height: 100),

                      const SizedBox(height: 10),

                      Text(
                        lang == 'en'
                            ? 'Create Account'
                            : 'إنشاء حساب جديد',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: primary,
                        ),
                      ),

                      const SizedBox(height: 25),

                      AuthInput(
                        label: lang == 'en' ? 'Full Name' : 'الاسم بالكامل',
                        controller: nameController,
                        icon: Icons.person_outline,
                      ),

                      AuthInput(
                        label: lang == 'en'
                            ? 'Email'
                            : 'البريد الإلكتروني',
                        controller: emailController,
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      AuthInput(
                        label: lang == 'en' ? 'Phone' : 'رقم الهاتف',
                        controller: phoneController,
                        icon: Icons.phone_android_outlined,
                        keyboardType: TextInputType.phone,
                      ),

                      AuthInput(
                        label: lang == 'en' ? 'Address' : 'العنوان',
                        controller: addressController,
                        icon: Icons.home_outlined,
                      ),

                      AuthInput(
                        label: lang == 'en' ? 'Password' : 'كلمة المرور',
                        controller: passwordController,
                        icon: Icons.lock_outline,
                        isPass: true,
                        checkLength: true,
                        action: TextInputAction.done,
                      ),

                      const SizedBox(height: 30),

                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: loading ? null : _handleSignUp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          child: loading
                              ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                              : Text(
                            lang == 'en' ? 'Register' : 'تسجيل',
                            style: const TextStyle(
                              fontSize: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
