import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../controllers/language_controller.dart';
import 'widgets.dart';

class LanguageScreen extends GetView<LanguageController> {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fromSettings = Get.arguments == 'settings';

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  'choose_language_title'.tr,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, height: 1.15),
                ),
                const SizedBox(height: 8),
                Text(
                  'choose_language_sub'.tr,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 14.5),
                ),
              ]),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              itemCount: controller.languages.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, i) => Obx(() {
                final sel = controller.selected.value == i;
                return GestureDetector(
                  onTap: () => controller.select(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.primarySoft : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: sel ? AppColors.primary : AppColors.border, width: sel ? 1.6 : 1),
                    ),
                    child: Row(children: [
                      Text(
                        controller.languages[i],
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: sel ? AppColors.primaryDeep : AppColors.text,
                        ),
                      ),
                      const Spacer(),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: sel ? AppColors.primary : Colors.transparent,
                          border: Border.all(color: sel ? AppColors.primary : AppColors.border, width: 1.6),
                        ),
                        child: sel ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
                      ),
                    ]),
                  ),
                );
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
            child: PrimaryButton(
              label: 'continue'.tr,
              onPressed: () {
                if (fromSettings) {
                  Get.back();
                } else {
                  Get.toNamed(Routes.phone);
                }
              },
            ),
          ),
        ]),
      ),
    );
  }
}
