import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import 'widgets.dart';

/// "Funds" tab page: curved orange header + 5 action cards.
/// Opened as its own page (Routes.funds) from the Funds item in the bottom bar.
class FundsScreen extends StatelessWidget {
  const FundsScreen({super.key});

  static const _bg = Color(0xFFEEEEEE);

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String, VoidCallback)>[
      (
        Icons.account_balance_wallet_rounded,
        'add_fund'.tr,
        'add_fund_sub'.tr,
        () => Get.toNamed(Routes.addFund),
      ),
      (
        Icons.history_rounded,
        'add_history'.tr,
        'add_history_sub'.tr,
        () => Get.toNamed(Routes.addFundHistory),
      ),
      (
        Icons.atm_rounded,
        'withdraw_funds'.tr,
        'withdraw_funds_sub'.tr,
        () => Get.toNamed(Routes.withdraw),
      ),
      (
        Icons.history_rounded,
        'withdraw_history'.tr,
        'withdraw_history_sub'.tr,
        () => Get.toNamed(Routes.withdrawHistory),
      ),
      (
        Icons.account_balance_rounded,
        'add_bank_details'.tr,
        'add_bank_details_sub'.tr,
        () => Get.toNamed(Routes.bankDetails),
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: Column(
          children: [
            CurvedHeader(title: 'funds'.tr),
            Expanded(
              child: SafeArea(
                top: false,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 24, 14, 20),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => FeatureCard(
                    icon: items[i].$1,
                    title: items[i].$2,
                    subtitle: items[i].$3,
                    onTap: items[i].$4,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
