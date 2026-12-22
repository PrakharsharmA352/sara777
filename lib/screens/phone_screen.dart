import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import 'auth_widgets.dart';

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});

  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _continue() {
    final phone = _phoneCtrl.text.trim();
    if (phone.length < 10) {
      Get.snackbar('error'.tr, 'enter_phone_hint'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    Get.toNamed(Routes.register, arguments: phone);
  }

  @override
  Widget build(BuildContext context) => PhoneSheetScaffold(
        title: 'enter_mobile_title'.tr,
        child: Column(children: [
          const PhoneArtBlock(),
          PhoneCard(controller: _phoneCtrl, onContinue: _continue),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Get.toNamed(Routes.login),
            child: Text(
              'login_account'.tr,
              style: const TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 16),
        ]),
      );
}
