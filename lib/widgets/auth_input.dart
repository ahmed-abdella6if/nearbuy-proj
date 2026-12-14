import 'package:flutter/material.dart';

import 'package:aha/utils/ui.dart';

/// Text field used on the login and register screens. It checks what was typed
/// (email format, phone length, password length) and lets passwords be shown.
class AuthInput extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final bool isPass;
  final bool checkLength; // password rules only when creating one
  final TextInputType keyboardType;
  final TextInputAction action;

  const AuthInput({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    this.isPass = false,
    this.checkLength = false,
    this.keyboardType = TextInputType.text,
    this.action = TextInputAction.next,
  });

  @override
  State<AuthInput> createState() => _AuthInputState();
}

class _AuthInputState extends State<AuthInput> {
  bool _hidden = true;

  String? _validate(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return tr('Required', 'مطلوب');
    if (widget.keyboardType == TextInputType.emailAddress &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
      return tr('Enter a valid email', 'اكتب بريداً صحيحاً');
    }
    if (widget.keyboardType == TextInputType.phone && v.replaceAll(RegExp(r'\D'), '').length < 8) {
      return tr('Enter a valid phone number', 'اكتب رقم هاتف صحيح');
    }
    if (widget.isPass && widget.checkLength && v.length < 6) {
      return tr('At least 6 characters', '6 أحرف على الأقل');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: widget.controller,
        obscureText: widget.isPass && _hidden,
        keyboardType: widget.keyboardType,
        textInputAction: widget.action,
        autocorrect: !widget.isPass,
        validator: _validate,
        decoration: InputDecoration(
          prefixIcon: Icon(widget.icon, color: primary),
          suffixIcon: widget.isPass
              ? IconButton(
                  tooltip: _hidden ? tr('Show password', 'إظهار كلمة المرور') : tr('Hide password', 'إخفاء كلمة المرور'),
                  icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _hidden = !_hidden),
                )
              : null,
          labelText: widget.label,
          filled: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}
