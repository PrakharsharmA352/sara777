import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';
import 'games_list.dart';

/// Starline or Galidesawar games, opened from the home screen with the category as argument.
class SideGamesScreen extends StatefulWidget {
  const SideGamesScreen({super.key});

  @override
  State<SideGamesScreen> createState() => _SideGamesScreenState();
}

class _SideGamesScreenState extends State<SideGamesScreen> {
  final String _category = Get.arguments == 'gali' ? 'gali' : 'starline';
  final AppSession _session = Get.find<AppSession>();
  Timer? _timer;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    // Same pace as the home list, so results and closing times stay fresh.
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    String? error;
    try {
      await _session.fetchSideMarkets(_category);
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Server unreachable';
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: Get.back,
          ),
          title: Text(
            (_category == 'gali' ? 'galidesawar' : 'starline').tr,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500),
          ),
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _load,
            child: Obx(() {
              final games = _session.sideMarkets[_category] ?? const [];
              if (games.isEmpty && _loading) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }
              if (games.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 140),
                    Center(
                      child: Text(
                        _error ?? 'no_records_yet'.tr,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  ],
                );
              }
              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(9, 8, 9, 10),
                itemCount: games.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: MarketCard(market: games[i], category: _category),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
