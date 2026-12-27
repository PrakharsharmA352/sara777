import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_cards.dart';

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('CHANGE PASSWORD', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Text('Dashboards  /  Change Password', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ],
        ),
        const SizedBox(height: 20),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            decoration: skoteCardDecoration(),
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_message != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (_isError ? AppColors.danger : AppColors.success).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      _message!,
                      style: TextStyle(
                        fontSize: 13,
                        color: _isError ? AppColors.danger : AppColors.success,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const Text('Old Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                TextField(
                  controller: _oldCtrl,
                  obscureText: true,
                  decoration: _dec('Enter current password'),
                ),
                const SizedBox(height: 14),
                const Text('New Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                TextField(
                  controller: _newCtrl,
                  obscureText: true,
                  decoration: _dec('Enter new password'),
                ),
                const SizedBox(height: 14),
                const Text('Confirm Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                TextField(
                  controller: _confirmCtrl,
                  obscureText: true,
                  onSubmitted: (_) => _submit(),
                  decoration: _dec('Confirm new password'),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    child: Text(_loading ? 'Updating...' : 'Update Password',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _dec(String hint) => InputDecoration(
        isDense: true,
        hintText: hint,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
      );
}
