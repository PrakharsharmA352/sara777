import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';
import 'auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _mobileCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _mobileCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final mobile = _mobileCtrl.text.trim();
    final pass = _passCtrl.text;
    if (mobile.length < 10 || pass.isEmpty) {
      Get.snackbar('error'.tr, 'enter_phone_hint'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _loading = true);
    try {
      final session = Get.find<AppSession>();
      final data = await session.api.post('/auth/login', {
        'mobile': mobile,
        'password': pass,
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
        title: 'login_account'.tr,
        children: [
          FilledField(hint: 'mobile_number'.tr, controller: _mobileCtrl, keyboard: TextInputType.phone),
          FilledField(hint: 'password'.tr, controller: _passCtrl, password: true),
          const SizedBox(height: 16),
          OrangeButton(
            label: 'login'.tr,
            letterSpacing: 0,
            loading: _loading,
            onPressed: _login,
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Get.toNamed(Routes.phone),
            child: Text(
              'create_account'.tr,
              style: const TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 8),
          const WhatsappCircle(),
        ],
      );
}
