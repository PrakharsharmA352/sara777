import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';
import 'auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _mobileCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    if (arg is String && arg.isNotEmpty) {
      _mobileCtrl.text = arg;
    }
  }

  @override
  void dispose() {
    _mobileCtrl.dispose();
    _nameCtrl.dispose();
    _passCtrl.dispose();
    _refCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final mobile = _mobileCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    final pass = _passCtrl.text;
    if (mobile.length < 10 || name.isEmpty || pass.length < 4) {
      Get.snackbar('error'.tr, 'err_new_password'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _loading = true);
    try {
      final session = Get.find<AppSession>();
      final data = await session.api.post('/auth/register', {
        'mobile': mobile,
        'name': name,
        'password': pass,
        if (_refCtrl.text.trim().isNotEmpty) 'referral_code': _refCtrl.text.trim(),
      });
      await session.saveAuth(
        data['token'] as String,
        Map<String, dynamic>.from(data['user'] as Map),
      );
      Get.offAllNamed(Routes.home);
    } on ApiException catch (e) {
      Get.snackbar('error'.tr, e.message, snackPosition: SnackPosition.BOTTOM);
    } catch (_) {
      Get.snackbar('error'.tr, 'Server unreachable', snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
        title: 'create_account'.tr,
        children: [
          FilledField(hint: 'mobile_number'.tr, controller: _mobileCtrl, keyboard: TextInputType.phone),
          FilledField(hint: 'username'.tr, controller: _nameCtrl),
          FilledField(hint: 'password'.tr, controller: _passCtrl, password: true),
          FilledField(hint: 'referral_optional'.tr, controller: _refCtrl),
          const SizedBox(height: 16),
          OrangeButton(
            label: 'register'.tr,
            letterSpacing: 1.2,
            loading: _loading,
            onPressed: _register,
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Get.toNamed(Routes.login),
            child: Text(
              'login_account'.tr,
              style: const TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          const WhatsappCircle(),
        ],
      );
}
