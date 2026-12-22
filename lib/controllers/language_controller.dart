import 'dart:ui';

import 'package:get/get.dart';

import 'app_session.dart';

class LanguageController extends GetxController {
  final languages = const [
    'English',
    'हिन्दी',
    'বাংলা',
    'ಕನ್ನಡ',
    'తెలుగు',
    'ગુજરાતી',
    'मराठी',
    'தமிழ்',
  ];

  final locales = const [
    Locale('en', 'US'),
    Locale('hi', 'IN'),
    Locale('bn', 'IN'),
    Locale('kn', 'IN'),
    Locale('te', 'IN'),
    Locale('gu', 'IN'),
    Locale('mr', 'IN'),
    Locale('ta', 'IN'),
  ];

  final localeCodes = const [
    'en_US',
    'hi_IN',
    'bn_IN',
    'kn_IN',
    'te_IN',
    'gu_IN',
    'mr_IN',
    'ta_IN',
  ];

  final selected = 0.obs;

  void applySavedIndex(int i) {
    if (i < 0 || i >= locales.length) return;
    selected.value = i;
    Get.updateLocale(locales[i]);
  }

  void select(int i) {
    if (i < 0 || i >= locales.length) return;
    selected.value = i;
    Get.updateLocale(locales[i]);
    Get.forceAppUpdate();
    if (Get.isRegistered<AppSession>()) {
      Get.find<AppSession>().saveLanguageIndex(i, localeCodes[i]);
    }
  }
}
