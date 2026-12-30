import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';

/// "Game Rates" screen backed by GET /api/v1/rates.
class GameRatesScreen extends StatefulWidget {
  const GameRatesScreen({super.key});

  @override
  State<GameRatesScreen> createState() => _GameRatesScreenState();
}

class _GameRatesScreenState extends State<GameRatesScreen> {
  /// The server still lists these, but the app no longer offers them.
  static const _removedModes = {'red_jodi', 'two_digit_pana'};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() {
    final session = Get.find<AppSession>();
    return Future.wait([
      session.fetchRates(),
      session.fetchSideRates('starline'),
      session.fetchSideRates('gali'),
    ]);
  }

  List<(String, String)> _rows(List<Map<String, dynamic>> rates) => [
        for (final r in rates)
          (
            '${r['mode_key']}'.tr != '${r['mode_key']}' ? '${r['mode_key']}'.tr : '${r['title'] ?? r['mode_key']}',
            '${_fmtNum(r['base_amount'])}-${_fmtNum(r['payout_amount'])}',
          ),
      ];

  String _fmtNum(dynamic v) {
    final d = double.tryParse('$v') ?? 0;
    return d == d.roundToDouble() ? '${d.toInt()}' : d.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: Get.back,
          ),
          title: Text(
            'game_rates'.tr,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500),
          ),
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(10, 14, 10, 24),
              child: Obx(() {
                final rows = _rows(
                  session.rates.where((r) => !_removedModes.contains(r['mode_key'])).toList(),
                );
                final starline = _rows(session.sideRates['starline'] ?? const []);
                final gali = _rows(session.sideRates['gali'] ?? const []);

                if (rows.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                  );
                }

                return Column(children: [
                  _RatesSection(lead: 'game'.tr, accent: 'rates'.tr, rows: rows),
                  if (starline.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _RatesSection(lead: 'starline'.tr, accent: 'rates'.tr, rows: starline),
                  ],
                  if (gali.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _RatesSection(lead: 'galidesawar'.tr, accent: 'rates'.tr, rows: gali),
                  ],
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _RatesSection extends StatelessWidget {
  final String lead;
  final String accent;
  final List<(String, String)> rows;

  const _RatesSection({
    required this.lead,
    required this.accent,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$lead ',
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextSpan(
                text: accent,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'best_game_rates_sub'.tr,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: Color(0xFF1E1E1E)),
        ),
        const SizedBox(height: 14),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4.5, color: AppColors.primary),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              row.$1,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            row.$2,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
