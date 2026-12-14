import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aha/app_state.dart';
import 'package:aha/pages/profile.dart';
import 'package:aha/services/profile_service.dart';
import 'package:aha/utils/ui.dart';

class EditProfileScreen extends StatefulWidget {
  static const String routeName = 'edit_profile_screen';
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _supabase = Supabase.instance.client;
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _password = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _uploading = false;
  bool _showPassword = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _address, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final p = await ProfileService.load();
      _name.text = (p?['name'] ?? '').toString();
      _email.text = (p?['email'] ?? _supabase.auth.currentUser?.email ?? '').toString();
      _phone.text = (p?['phone'] ?? '').toString();
      _address.text = (p?['address'] ?? '').toString();
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changePhoto() async {
    final hasPhoto = (AppState.profile.value?['avatar_url'] ?? '').toString().isNotEmpty;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(tr('Take a photo', 'التقاط صورة')),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(tr('Choose from gallery', 'اختيار من المعرض')),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            if (hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: Text(tr('Remove photo', 'حذف الصورة'), style: const TextStyle(color: Colors.red)),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;

    setState(() => _uploading = true);
    try {
      if (choice == 'remove') {
        await ProfileService.removeAvatar();
        if (mounted) showMessage(context, tr('Photo removed', 'تم حذف الصورة'));
      } else {
        final photo = await _picker.pickImage(
          source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 800,
          maxHeight: 800,
          imageQuality: 85,
        );
        if (photo == null) return;
        await ProfileService.uploadAvatar(photo);
        if (mounted) showMessage(context, tr('Profile photo updated', 'تم تحديث صورة الحساب'));
      }
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final user = _supabase.auth.currentUser!;
      await _supabase.from('Users').update({
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'preferred_language': AppState.language.value,
      }).eq('id', user.id);
      if (_password.text.isNotEmpty) {
        await _supabase.auth.updateUser(UserAttributes(password: _password.text));
        _password.clear();
      }
      await ProfileService.load();
      if (mounted) {
        showMessage(context, tr('Changes saved', 'تم حفظ التغييرات'));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) showMessage(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Edit Profile', 'تعديل الحساب'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    ValueListenableBuilder<Map<String, dynamic>?>(
                      valueListenable: AppState.profile,
                      builder: (context, p, _) => GestureDetector(
                        onTap: _uploading ? null : _changePhoto,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            UserAvatar(url: p?['avatar_url'] as String?, name: _name.text, radius: 56),
                            if (_uploading)
                              const CircleAvatar(
                                radius: 56,
                                backgroundColor: Colors.black38,
                                child: CircularProgressIndicator(color: Colors.white),
                              ),
                            PositionedDirectional(
                              end: 0,
                              bottom: 0,
                              child: CircleAvatar(
                                radius: 18,
                                backgroundColor: primary,
                                child: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _uploading ? null : _changePhoto,
                      child: Text(tr('Change photo', 'تغيير الصورة')),
                    ),
                    const SizedBox(height: 12),
                    _field(_name, tr('Full name', 'الاسم بالكامل'), Icons.person_outline,
                        validator: (v) => (v ?? '').trim().length < 2 ? tr('Enter your name', 'اكتب اسمك') : null),
                    _field(_email, tr('Email', 'البريد الإلكتروني'), Icons.email_outlined, enabled: false),
                    _field(_phone, tr('Phone', 'رقم الهاتف'), Icons.phone_outlined,
                        keyboard: TextInputType.phone,
                        validator: (v) => (v ?? '').trim().length < 8 ? tr('Enter a valid phone number', 'اكتب رقم هاتف صحيح') : null),
                    _field(_address, tr('Address', 'العنوان'), Icons.home_outlined),
                    _field(
                      _password,
                      tr('New password (optional)', 'كلمة مرور جديدة (اختياري)'),
                      Icons.lock_outline,
                      obscure: !_showPassword,
                      suffix: IconButton(
                        icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                      ),
                      validator: (v) => (v ?? '').isNotEmpty && v!.length < 6
                          ? tr('At least 6 characters', '6 أحرف على الأقل')
                          : null,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : Text(tr('Save changes', 'حفظ التغييرات'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    bool obscure = false,
    bool enabled = true,
    TextInputType? keyboard,
    Widget? suffix,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        obscureText: obscure,
        enabled: enabled,
        keyboardType: keyboard,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: suffix,
          filled: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}
