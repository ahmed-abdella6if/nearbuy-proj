import 'package:aha/app_state.dart';
import 'package:aha/pages/log_in.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return "Location disabled";

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      return "Permission denied";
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

      // 1. Sign up
      final res = await supabase.auth.signUp(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final user = res.user;

      if (user == null) {
        throw Exception("Signup failed");
      }

// بعد إنشاء الحساب → خزّن البيانات في Users table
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


      if (user != null) {
        // 2. Save to Users table
        await supabase.from('Users').upsert({
          'id': user.id,
          'name': nameController.text.trim(),
          'email': emailController.text.trim(),
          'phone': phoneController.text.trim(),
          'address': addressController.text.trim(),
          'location': location,
          'preferred_language': AppState.language.value,

          // 🔥 NEW (مهم للمستقبل)
          'role': 'customer',
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppState.language.value == 'en'
                    ? 'Account created successfully'
                    : 'تم إنشاء الحساب بنجاح'
              ),
            ),
          );

          Navigator.pushReplacementNamed(context, LoginScreen.routeName);
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red,
        ),
      );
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
            isDark ? Colors.lightBlueAccent : const Color(0xFF2E7D32);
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

                      _CustomInput(
                        label: lang == 'en' ? 'Full Name' : 'الاسم بالكامل',
                        controller: nameController,
                        icon: Icons.person_outline,
                        isDark: isDark,
                      ),

                      _CustomInput(
                        label: lang == 'en'
                            ? 'Email'
                            : 'البريد الإلكتروني',
                        controller: emailController,
                        icon: Icons.email_outlined,
                        isDark: isDark,
                        keyboardType: TextInputType.emailAddress,
                      ),

                      _CustomInput(
                        label: lang == 'en' ? 'Phone' : 'رقم الهاتف',
                        controller: phoneController,
                        icon: Icons.phone_android_outlined,
                        isDark: isDark,
                        keyboardType: TextInputType.phone,
                      ),

                      _CustomInput(
                        label: lang == 'en' ? 'Address' : 'العنوان',
                        controller: addressController,
                        icon: Icons.home_outlined,
                        isDark: isDark,
                      ),

                      _CustomInput(
                        label: lang == 'en' ? 'Password' : 'كلمة المرور',
                        controller: passwordController,
                        icon: Icons.lock_outline,
                        isDark: isDark,
                        isPass: true,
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

// 🔧 INPUT WIDGET
class _CustomInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final bool isDark;
  final bool isPass;
  final TextInputType keyboardType;

  const _CustomInput({
    required this.label,
    required this.controller,
    required this.icon,
    required this.isDark,
    this.isPass = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: isPass,
        keyboardType: keyboardType,
        style: TextStyle(
          color: isDark ? Colors.white : Colors.black87,
        ),
        validator: (val) =>
        val == null || val.isEmpty ? 'Required' : null,
        decoration: InputDecoration(
          prefixIcon: Icon(
            icon,
            color: isDark ? Colors.lightBlueAccent : const Color(0xFF2E7D32),
          ),
          labelText: label,
          filled: true,
          fillColor:
          isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}