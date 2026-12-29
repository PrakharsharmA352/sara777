import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final oldPass = _oldCtrl.text;
    final newPass = _newCtrl.text;
    final confirm = _confirmCtrl.text;

    if (oldPass.isEmpty || newPass.length < 4) {
      setState(() {
        _isError = true;
        _message = 'Old password and new password (min 4 characters) are required.';
      });
      return;
    }
    if (newPass != confirm) {
      setState(() {
        _isError = true;
        _message = 'New password and confirm password do not match.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      await AdminApi.instance.post('/admin/change-password', {
        'old_password': oldPass,
        'new_password': newPass,
        'confirm_password': confirm,
      });
      _oldCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
      if (mounted) {
        setState(() {
          _isError = false;
          _message = 'Admin password updated successfully!';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _message = '$e';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tone = _isError ? AppColors.danger : AppColors.success;
    return Center(
      child: FractionallySizedBox(
        widthFactor: isPhone(context) ? 1 : 0.488,
        child: SkCard(
          title: 'Change Password',
          bottom: 36,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_message != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(_message!, style: TextStyle(fontSize: 13, color: tone)),
                ),
                const SizedBox(height: 16),
              ],
              SkField('Old Password', SkInput(_oldCtrl, hint: 'Enter Old Password', obscure: true)),
              const SizedBox(height: 16),
              SkField('New Password', SkInput(_newCtrl, hint: 'Enter New Password', obscure: true)),
              const SizedBox(height: 16),
              SkField(
                'Confirm Password',
                SkInput(_confirmCtrl, hint: 'Enter Confirm Password', obscure: true, onSubmitted: (_) => _submit()),
              ),
              const SizedBox(height: 16),
              SkButton(_loading ? 'Updating...' : 'Update Password', onPressed: _loading ? null : _submit),
            ],
          ),
        ),
      ),
    );
  }
}
