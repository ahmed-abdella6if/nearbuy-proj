// -------------------
// Login Screen (UPDATED)
// -------------------
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aha/app_state.dart';
import 'package:aha/roote.dart';
import 'package:aha/pages/register.dart';

class LoginScreen extends StatefulWidget {
  static const String routeName = 'login_screen';
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  final supabase = Supabase.instance.client;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _prefillUser();

    _animationController =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _prefillUser() {
    final user = supabase.auth.currentUser;
    if (user != null && user.email != null) {
      emailController.text = user.email!;
    }
  }

  // 🔥 UPDATED LOGIN FUNCTION
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final res = await supabase.auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (res.session != null) {
        final userId = res.user!.id;

        // 🏪 check supermarket
        final market = await supabase
            .from('supermarkets')
            .select()
            .eq('owner_id', userId)
            .maybeSingle();

        if (market != null) {
          // 🏪 Supermarket owners use the NearBuy dashboard website,
          // not the phone app, so sign them out with a message.
          await supabase.auth.signOut();
          _showSnackBar(
            'This is a supermarket account. Please use the NearBuy dashboard website.',
            isError: true,
          );
        } else {
          // 👤 Normal customer
          AppState.role = 'customer';

          if (mounted) {
            Navigator.pushReplacementNamed(
              context,
              RootScreen.routeName,
            );
          }
        }
      }
    } on PostgrestException catch (e) {
      _showSnackBar("Database error: ${e.message}", isError: true);
    } on AuthException catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (e) {
      _showSnackBar(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppState.isDarkMode,
      builder: (context, isDark, _) {
        return ValueListenableBuilder<String>(
          valueListenable: AppState.language,
          builder: (context, lang, _) {
            final primary = isDark ? Colors.lightBlueAccent : const Color(0xFF2E7D32);
            final bg = isDark ? const Color(0xFF121212) : Colors.grey.shade100;
            final card = isDark ? const Color(0xFF1E1E1E) : Colors.white;

            return Scaffold(
              backgroundColor: bg,
              body: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FadeTransition(
                            opacity: _fadeAnimation,
                            child: Container(
                              height: 180,
                              width: 180,
                              color: Colors.white,
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.store, size: 100),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            lang == 'en' ? 'Welcome Back!' : 'مرحباً بعودتك',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 30),

                          _CustomInput(
                            label: lang == 'en' ? 'Email' : 'البريد الإلكتروني',
                            controller: emailController,
                            icon: Icons.email_outlined,
                            isDark: isDark,
                            keyboardType: TextInputType.emailAddress,
                          ),

                          _CustomInput(
                            label: lang == 'en' ? 'Password' : 'كلمة المرور',
                            controller: passwordController,
                            icon: Icons.lock_outline,
                            isDark: isDark,
                            isPass: true,
                          ),

                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton(
                              onPressed: loading ? null : _handleLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                elevation: 0,
                              ),
                              child: loading
                                  ? const CircularProgressIndicator(
                                  color: Colors.white)
                                  : Text(
                                lang == 'en' ? 'Login' : 'دخول',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          TextButton(
                            onPressed: () => Navigator.pushNamed(
                                context, RegisterScreen.routeName),
                            child: Text(
                              lang == 'en'
                                  ? "Don't have an account? Sign up"
                                  : 'ليس لديك حساب؟ سجل الآن',
                              style: TextStyle(
                                color: primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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

// ----------------------
// Custom Input Widget
// ----------------------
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
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return AppState.language.value == 'en' ? 'Required' : 'مطلوب';
          }
          return null;
        },
        decoration: InputDecoration(
          prefixIcon: Icon(icon,
              color: isDark ? Colors.lightBlueAccent : const Color(0xFF2E7D32)),
          labelText: label,
          filled: true,
          fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}