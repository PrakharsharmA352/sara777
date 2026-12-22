import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../controllers/app_session.dart';

/// "Add Point" screen opened from Funds > Add Fund or Home > Add Fund.
class AddFundScreen extends StatefulWidget {
  const AddFundScreen({super.key});

  @override
  State<AddFundScreen> createState() => _AddFundScreenState();
}

class _AddFundScreenState extends State<AddFundScreen> {
  final _amount = TextEditingController();
  static const _quick = [100, 500, 1000, 5000];

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final session = Get.find<AppSession>();
    final minDeposit = session.minDeposit;
    final v = int.tryParse(_amount.text.trim()) ?? 0;
    if (v < minDeposit) {
      Get.snackbar('invalid_amount'.tr, 'Minimum deposit is ₹$minDeposit',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }
    Get.toNamed(Routes.payment, arguments: v);
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();
    const serif = TextStyle(
      fontFamily: 'serif',
      color: Colors.white,
      fontSize: 15,
      height: 1.6,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFFF4F4F4),
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F4F4),
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: Get.back,
          ),
          title: Text('add_point'.tr,
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500)),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(0, 44, 0, 24),
            child: Column(children: [
              Obx(() => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 51),
                    padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(children: [
                      Text('MINIMUM DEPOSIT ${session.minDeposit}/-', textAlign: TextAlign.center, style: serif),
                      const SizedBox(height: 8),
                      Text(
                        '${session.bonusPercent}% BONUS ON DEPOSIT ${session.bonusMinDeposit}/- OR MORE',
                        textAlign: TextAlign.center,
                        style: serif,
                      ),
                    ]),
                  )),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 22),
                padding: const EdgeInsets.fromLTRB(23, 24, 23, 22),
                color: Colors.white,
                child: Column(children: [
                  Obx(() => Text(
                        session.userName.value.isNotEmpty ? session.userName.value : 'player_one'.tr,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                      )),
                  const SizedBox(height: 20),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    color: AppColors.primary,
                    child: Column(children: [
                      Text('available_balance'.tr,
                          style: const TextStyle(color: Colors.white, fontSize: 16)),
                      const SizedBox(height: 10),
                      Obx(() => Text(
                            '₹ ${session.formatBalance()}',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                          )),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _amount,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: const TextStyle(fontSize: 18),
                    decoration: InputDecoration(
                      hintText: 'enter_amount'.tr,
                      hintStyle: const TextStyle(color: AppColors.primary, fontSize: 20),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: const BorderSide(color: Color(0xFFBDBDBD)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: const BorderSide(color: Color(0xFFBDBDBD)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 3.9,
                    children: [
                      for (final q in _quick)
                        Material(
                          color: const Color(0xFF0D0D0D),
                          elevation: 3,
                          borderRadius: BorderRadius.circular(30),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(30),
                            onTap: () => setState(() {
                              _amount.text = '$q';
                              _amount.selection =
                                  TextSelection.collapsed(offset: _amount.text.length);
                            }),
                            child: Center(
                              child: Text('$q',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ]),
              ),
              const SizedBox(height: 50),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                    ),
                    child: Text('add_point_upper'.tr,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
