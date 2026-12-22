import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import 'widgets.dart';

/// "Game Rates" screen backed by GET /api/v1/rates.
class GameRatesScreen extends StatefulWidget {
  const GameRatesScreen({super.key});

  @override
  State<GameRatesScreen> createState() => _GameRatesScreenState();
}

class _GameRatesScreenState extends State<GameRatesScreen> {
  @override
  void initState() {
    super.initState();
    Get.find<AppSession>().fetchRates();
  }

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
        backgroundColor: const Color(0xFFF6F6F6),
        body: Column(
          children: [
            CurvedHeader(title: 'game_rates'.tr, leftPadding: 56),
            Expanded(
              child: SafeArea(
                top: false,
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: session.fetchRates,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 16),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 18, 12, 22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: const Color(0xFFE0E0E0)),
                      ),
                      child: Obx(() {
                        final rows = session.rates.map((r) {
                          final key = '${r['mode_key'] ?? ''}';
                          final label = key.tr != key ? key.tr : '${r['title'] ?? key}';
                          final rateText =
                              '${_fmtNum(r['base_amount'])}-${_fmtNum(r['payout_amount'])}';
                          return (label, rateText);
                        }).toList();

                        if (rows.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                          );
                        }

                        return _RatesSection(
                          lead: 'game'.tr,
                          accent: 'rates'.tr,
                          rows: rows,
                        );
                      }),
                    ),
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
