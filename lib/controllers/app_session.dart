import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/routes.dart';
import '../services/api_service.dart';
import 'language_controller.dart';

/// Global reactive session, wallet, markets, rates, and settings controller.
class AppSession extends GetxController {
  final ApiService api = ApiService();

  final isLoggedIn = false.obs;
  final userId = 0.obs;
  final userName = ''.obs;
  final userMobile = ''.obs;
  final userEmail = ''.obs;
  final walletBalance = 0.0.obs;
  final referralCode = ''.obs;
  final canBet = true.obs;
  final resultAlerts = true.obs;

  final markets = <Map<String, dynamic>>[].obs;
  final rates = <Map<String, dynamic>>[].obs;
  /// Starline and Galidesawar games and rates, by category ('starline', 'gali').
  final sideMarkets = <String, List<Map<String, dynamic>>>{}.obs;
  final sideRates = <String, List<Map<String, dynamic>>>{}.obs;

  final settings = <String, dynamic>{}.obs;
  final marketsLoading = false.obs;

  static const _kToken = 'sara777_token';
  static const _kUser = 'sara777_user';
  static const _kLang = 'sara777_lang_idx';

  Timer? _walletTimer;
  late final AppLifecycleListener _lifecycle;

  /// Often enough for money approved in the admin panel to show without leaving the page.
  static const _walletEvery = Duration(seconds: 10);

  @override
  void onInit() {
    super.onInit();
    _lifecycle = AppLifecycleListener(
      onShow: () {
        _watchWallet();
        _checkWallet();
      },
      onHide: () => _walletTimer?.cancel(),
    );
    _watchWallet();
  }

  @override
  void onClose() {
    _walletTimer?.cancel();
    _lifecycle.dispose();
    super.onClose();
  }

  void _watchWallet() {
    _walletTimer?.cancel();
    _walletTimer = Timer.periodic(_walletEvery, (_) => _checkWallet());
  }

  Future<void> _checkWallet() async {
    if (!isLoggedIn.value) return;
    final before = walletBalance.value;
    await refreshProfile();
    if (!isLoggedIn.value) {
      // Logged out or blocked from the admin panel.
      Get.offAllNamed(Routes.login);
      return;
    }
    final added = walletBalance.value - before;
    if (added >= 0.01) {
      Get.snackbar(
        'payment'.tr,
        '₹${added.toStringAsFixed(added == added.roundToDouble() ? 0 : 2)} added to your wallet.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    }
  }

  Future<bool> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final langIdx = prefs.getInt(_kLang);
    if (langIdx != null && Get.isRegistered<LanguageController>()) {
      Get.find<LanguageController>().applySavedIndex(langIdx);
    }

    final savedToken = prefs.getString(_kToken);
    final savedUser = prefs.getString(_kUser);
    if (savedToken != null && savedToken.isNotEmpty) {
      api.token = savedToken;
      isLoggedIn.value = true;
      if (savedUser != null) {
        try {
          _applyUserMap(jsonDecode(savedUser) as Map<String, dynamic>);
        } catch (_) {}
      }
      await Future.wait([refreshProfile(), loadPublicData()]);
      return isLoggedIn.value;
    }

    await loadPublicData();
    return false;
  }

  Future<void> saveLanguageIndex(int index, String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLang, index);
    if (isLoggedIn.value) {
      try {
        await api.put('/auth/preferences', {'lang_code': langCode});
      } catch (_) {}
    }
  }

  Future<void> saveAuth(String token, Map<String, dynamic> user) async {
    api.token = token;
    isLoggedIn.value = true;
    _applyUserMap(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUser, jsonEncode(user));
    await loadPublicData();
  }

  void _applyUserMap(Map<String, dynamic> u) {
    userId.value = int.tryParse('${u['id'] ?? 0}') ?? 0;
    userName.value = (u['name'] as String?) ?? '';
    userMobile.value = (u['mobile'] as String?) ?? '';
    userEmail.value = (u['email'] as String?) ?? '';
    walletBalance.value = double.tryParse('${u['wallet_balance'] ?? 0}') ?? 0.0;
    referralCode.value = (u['referral_code'] as String?) ?? '';
    canBet.value = u['can_bet'] == true || u['can_bet'] == 1;
    resultAlerts.value = u['result_alerts'] != false && u['result_alerts'] != 0;
  }

  Future<void> refreshProfile() async {
    if (!isLoggedIn.value) return;
    try {
      final data = await api.get('/auth/me');
      if (data is Map<String, dynamic>) {
        _applyUserMap(data);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kUser, jsonEncode(data));
      }
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await logout(redirect: false);
      }
    } catch (_) {}
  }

  Future<void> loadPublicData() async {
    await Future.wait([fetchMarkets(), fetchRates(), fetchSettings()]);
  }

  Future<void> fetchMarkets() async {
    marketsLoading.value = true;
    try {
      final data = await api.get('/markets');
      if (data is List) {
        markets.assignAll(data.cast<Map<String, dynamic>>());
      }
    } catch (_) {
    } finally {
      marketsLoading.value = false;
    }
  }

  Future<void> fetchRates() async {
    try {
      final data = await api.get('/rates');
      if (data is List) {
        rates.assignAll(data.cast<Map<String, dynamic>>());
      }
    } catch (_) {}
  }

  /// Throws when the server cannot be reached, so the screen can say so.
  Future<void> fetchSideMarkets(String category) async {
    final data = await api.get('/markets', query: {'category': category});
    if (data is List) sideMarkets[category] = data.cast<Map<String, dynamic>>();
  }

  Future<void> fetchSideRates(String category) async {
    try {
      final data = await api.get('/rates', query: {'category': category});
      if (data is List) sideRates[category] = data.cast<Map<String, dynamic>>();
    } catch (_) {}
  }

  Future<void> fetchSettings() async {
    try {
      final data = await api.get('/settings');
      if (data is Map<String, dynamic>) {
        settings.assignAll(data);
      }
    } catch (_) {}
  }

  void updateBalance(double newBalance) {
    walletBalance.value = newBalance;
  }

  Future<void> logout({bool redirect = true}) async {
    api.token = null;
    isLoggedIn.value = false;
    userId.value = 0;
    userName.value = '';
    userMobile.value = '';
    userEmail.value = '';
    walletBalance.value = 0.0;
    referralCode.value = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
    if (redirect) {
      Get.offAllNamed(Routes.login);
    }
  }

  // Dynamic settings helpers
  Map<String, dynamic> get _mainCfg =>
      (settings['main'] as Map<String, dynamic>?) ?? const {};
  Map<String, dynamic> get _contactCfg =>
      (settings['contact'] as Map<String, dynamic>?) ?? const {};
  Map<String, dynamic> get _howCfg =>
      (settings['how_to_play'] as Map<String, dynamic>?) ?? const {};

  String get marqueeText =>
      (_mainCfg['marquee_text'] as String?) ?? 'welcome_banner'.tr;
  String get withdrawMarquee =>
      (_mainCfg['withdraw_marquee'] as String?) ?? 'withdraw_marquee'.tr;
  int get minDeposit => (_mainCfg['min_deposit'] as num?)?.toInt() ?? 100;
  int get bonusMinDeposit => (_mainCfg['bonus_min_deposit'] as num?)?.toInt() ?? 2000;
  int get bonusPercent => (_mainCfg['bonus_percent'] as num?)?.toInt() ?? 5;
  int get minWithdraw => (_mainCfg['min_withdraw'] as num?)?.toInt() ?? 1000;
  String get upiId => (_mainCfg['upi_id'] as String?) ?? '3086866a@bandhan';

  String get whatsappHome => (_contactCfg['whatsapp_home'] as String?) ?? '9828107443';
  String get whatsappSupport => (_contactCfg['whatsapp_support'] as String?) ?? '8824143770';
  String get callNumber => (_contactCfg['call_number'] as String?) ?? '8824143770';
  String get supportEmail => (_contactCfg['email'] as String?) ?? 'support@sara777.com';
  String get youtubeUrl => (_howCfg['youtube_url'] as String?) ?? (_contactCfg['youtube_url'] as String?) ?? 'https://www.youtube.com';

  List<String> get howToPlaySteps {
    final list = _howCfg['steps'];
    if (list is List && list.isNotEmpty) {
      return list.map((e) => e.toString()).toList();
    }
    return [
      'how_step_1'.tr,
      'how_step_2'.tr,
      'how_step_3'.tr,
      'how_step_4'.tr,
      'how_step_5'.tr,
    ];
  }

  int minBidFor(String modeKey, {String category = 'main'}) {
    for (final r in category == 'main' ? rates : sideRates[category] ?? const <Map<String, dynamic>>[]) {
      if (r['mode_key'] == modeKey) {
        return (double.tryParse('${r['min_bid'] ?? 10}') ?? 10).round();
      }
    }
    return 10;
  }

  String formatBalance([double? val]) {
    final v = val ?? walletBalance.value;
    return v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2);
  }
}
