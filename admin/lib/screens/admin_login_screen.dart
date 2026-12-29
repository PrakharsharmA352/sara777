import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

class AdminLoginScreen extends StatefulWidget {
  final VoidCallback onSuccess;
  const AdminLoginScreen({super.key, required this.onSuccess});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Username and password are required');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await AdminApi.instance.post('/admin/login', {
        'email': email,
        'password': pass,
      });
      await AdminApi.instance.saveSession(
        data['token'] as String,
        Map<String, dynamic>.from(data['admin'] as Map),
      );
      widget.onSuccess();
    } on AdminApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Unable to connect to https://sara777.work/api/');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 96, 20, 20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 456),
            child: Container(
              decoration: skoteCardDecoration(),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [_buildBanner(), _buildForm()],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBanner() {
    return SizedBox(
      height: 177,
      child: Stack(
        children: [
          Container(height: 130.6, color: AppColors.softPrimary),
          Positioned(
            right: 5,
            bottom: 46.4,
            child: Image.asset(
              'assets/images/profile-img.png',
              height: 112,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          const Positioned(
            left: 24,
            top: 24,
            width: 210,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome Back !',
                  style: TextStyle(color: AppColors.primary, fontSize: 16.25, height: 1.2, fontWeight: FontWeight.w500),
                ),
                SizedBox(height: 7.5),
                Text(
                  'Sign in to continue to Admin Console.',
                  style: TextStyle(color: AppColors.primary, fontSize: 13, height: 1.5),
                ),
              ],
            ),
          ),
          Positioned(
            left: 20,
            top: 105,
            child: Container(
              width: 72,
              height: 72,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary),
              ),
              child: ClipOval(child: Image.asset('assets/images/logo1.png', fit: BoxFit.cover)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 31, 28, 52),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
            ),
            const SizedBox(height: 16),
          ],
          SkField('Username', SkInput(_emailCtrl, hint: 'Enter username')),
          const SizedBox(height: 16),
          SkField(
            'Password',
            SkInput(_passCtrl, hint: 'Enter password', obscure: true, onSubmitted: (_) => _submit()),
          ),
          const SizedBox(height: 16),
          SkButton(_loading ? 'Please wait...' : 'Log In', block: true, onPressed: _loading ? null : _submit),
        ],
      ),
    );
  }
}
