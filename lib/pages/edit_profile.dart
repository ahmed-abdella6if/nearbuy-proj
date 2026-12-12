import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:aha/app_state.dart';

class EditProfileScreen extends StatefulWidget {
  static const String routeName = 'edit_profile_screen';
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _locationController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _locationController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserData() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      final data = await _supabase
          .from('Users')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data != null) {
        _nameController.text = data['name'] ?? '';
        _emailController.text = data['email'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _addressController.text = data['address'] ?? '';
        _locationController.text = data['location'] ?? '';
      } else {
        _emailController.text = user.email ?? '';
      }
    } catch (e) {
      debugPrint("Fetch error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final user = _supabase.auth.currentUser;

    try {
      await _supabase.from('Users').upsert({
        'id': user!.id,
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'location': _locationController.text.trim(),
        'preferred_language': AppState.language.value,
      });

      if (_passwordController.text.isNotEmpty) {
        await _supabase.auth.updateUser(
          UserAttributes(password: _passwordController.text.trim()),
        );
        _passwordController.clear();
      }

      _showSnackBar(_translate('Info saved successfully'));
    } catch (e) {
      _showSnackBar(e.toString(), isError: true);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final primary = Theme.of(context).colorScheme.primary;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _translate(String key) {
    final isAr = AppState.language.value == 'ar';
    final translations = {
      'Edit Profile': {'en': 'Edit Profile', 'ar': 'تعديل الحساب'},
      'Name': {'en': 'Full Name', 'ar': 'الاسم بالكامل'},
      'Email': {'en': 'Email', 'ar': 'البريد الإلكتروني'},
      'Phone': {'en': 'Phone Number', 'ar': 'رقم الهاتف'},
      'Address': {'en': 'Address', 'ar': 'العنوان'},
      'Location': {'en': 'Location', 'ar': 'الموقع'},
      'Password': {'en': 'New Password (Optional)', 'ar': 'كلمة مرور جديدة'},
      'Save': {'en': 'Save Changes', 'ar': 'حفظ التغييرات'},
      'Info saved successfully': {'en': 'Changes saved!', 'ar': 'تم حفظ التغييرات!'},
    };
    return translations[key]?[isAr ? 'ar' : 'en'] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: AppState.isDarkMode,
      builder: (context, bool isDark, _) {
        final primary = Theme.of(context).colorScheme.primary;
        final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF121212) : Colors.grey[50],
          appBar: AppBar(
            backgroundColor: primary,
            elevation: 0,
            title: Text(_translate('Edit Profile')),
          ),
          body: _isLoading
              ? Center(
            child: CircularProgressIndicator(color: primary),
          )
              : SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildAvatar(context),
                  const SizedBox(height: 30),
                  _buildTextField('Name', _nameController, Icons.person, cardColor, textColor),
                  _buildTextField('Email', _emailController, Icons.email, cardColor, textColor),
                  _buildTextField('Phone', _phoneController, Icons.phone, cardColor, textColor),
                  _buildTextField('Address', _addressController, Icons.home, cardColor, textColor),
                  _buildTextField('Location', _locationController, Icons.location_on, cardColor, textColor),
                  _buildTextField('Password', _passwordController, Icons.lock, cardColor, textColor, isPass: true),
                  const SizedBox(height: 30),
                  _buildSaveButton(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        CircleAvatar(
          radius: 55,
          backgroundColor: primary.withOpacity(0.1),
          child: Icon(Icons.person, size: 60, color: primary),
        ),
        CircleAvatar(
          radius: 18,
          backgroundColor: primary,
          child: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildTextField(
      String label,
      TextEditingController controller,
      IconData icon,
      Color bg,
      Color text, {
        bool isPass = false,
      }) {
    final primary = Theme.of(context).colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: isPass,
        style: TextStyle(color: text),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: primary),
          labelText: _translate(label),
          labelStyle: const TextStyle(color: Colors.grey),
          filled: true,
          fillColor: bg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide(color: Colors.grey.withOpacity(0.1)),
          ),
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    final primary = Theme.of(context).colorScheme.primary;

    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _handleSave,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 0,
        ),
        child: _isSaving
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(
          _translate('Save'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
