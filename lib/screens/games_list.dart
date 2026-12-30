import 'dart:async';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/support_helper.dart';
import '../app/theme.dart';
import '../controllers/app_session.dart';

String _fmtTime(String? raw) {
  if (raw == null || raw.isEmpty) return '--:--';
  final parts = raw.split(':');
  if (parts.length < 2) return raw;
  final h = int.tryParse(parts[0]) ?? 0;
  final m = int.tryParse(parts[1]) ?? 0;
  final suffix = h >= 12 ? 'PM' : 'AM';
  final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
  return '${h12.toString().padLeft(2, '0')} ${m.toString().padLeft(2, '0')} $suffix';
}

class GamesList extends StatefulWidget {
  const GamesList({super.key});

  @override
  State<GamesList> createState() => _GamesListState();
}

class _GamesListState extends State<GamesList> {
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    // Keep home market timings & results fresh in sync with 1-minute backend cron.
    _syncTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted && Get.isRegistered<AppSession>()) {
        Get.find<AppSession>().fetchMarkets();
      }
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        await Future.wait([
          session.fetchMarkets(),
          session.refreshProfile(),
          session.fetchSettings(),
        ]);
      },
      child: Column(
        children: [
          const _WelcomeBanner(),
          const _HomeActionsRow(),
          Expanded(
            child: Obx(() {
              final list = session.markets;
              if (session.marketsLoading.value && list.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }
              if (list.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 80),
                    Center(
                      child: Text(
                        'no_records_yet'.tr,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  ],
                );
              }
              return ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(9, 4, 9, 10),
                itemCount: list.length,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: MarketCard(market: list[index]),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _HomeActionsRow extends StatelessWidget {
  const _HomeActionsRow();

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _HomePillButton(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'add_fund'.tr,
                  onTap: () => Get.toNamed(Routes.addFund),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HomePillButton(
                  icon: Icons.account_balance_outlined,
                  label: 'withdraw'.tr,
                  onTap: () => Get.toNamed(Routes.withdraw),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Row(
          //   children: [
          //     Expanded(
          //       child: _HomePillButton(
          //         icon: Icons.star_border_rounded,
          //         label: 'starline'.tr,
          //         onTap: () => Get.toNamed(Routes.sideGames, arguments: 'starline'),
          //       ),
          //     ),
          //     const SizedBox(width: 12),
          //     Expanded(
          //       child: _HomePillButton(
          //         icon: Icons.casino_outlined,
          //         label: 'galidesawar'.tr,
          //         onTap: () => Get.toNamed(Routes.sideGames, arguments: 'gali'),
          //       ),
          //     ),
          //   ],
          // ),
          // const SizedBox(height: 10),
          Obx(() {
            final phone = session.whatsappHome;
            return GestureDetector(
              onTap: () => SupportHelper.openSupportMessage(customPhone: phone),
              child: Padding(
                padding: const EdgeInsets.only(left: 10, bottom: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: AppColors.whatsapp,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white, size: 17),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      phone,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _HomePillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _HomePillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF6B744),
      borderRadius: BorderRadius.circular(30),
      elevation: 1.5,
      shadowColor: const Color(0x33000000),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: const Color(0xFF1E1E1E)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E1E1E),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeBanner extends StatefulWidget {
  const _WelcomeBanner();

  @override
  State<_WelcomeBanner> createState() => _WelcomeBannerState();
}

class _WelcomeBannerState extends State<_WelcomeBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const TextStyle textStyle = TextStyle(
    color: Color(0xFFE53935),
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();

    return Obx(() {
      final message = session.marqueeText;
      return SizedBox(
        height: 33,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final painter = TextPainter(
              text: TextSpan(text: message, style: textStyle),
              textDirection: TextDirection.ltr,
            )..layout();

            final textWidth = painter.width;
            const gap = 40.0;
            final cycleWidth = textWidth + gap;
            final count = (constraints.maxWidth / cycleWidth).ceil() + 2;

            return ClipRect(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final offset = _controller.value * cycleWidth;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (int index = -1; index < count; index++)
                        Positioned(
                          left: index * cycleWidth - offset,
                          top: 7,
                          child: Text(
                            message,
                            style: textStyle,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      );
    });
  }
}

class MarketCard extends StatelessWidget {
  final Map<String, dynamic> market;

  /// 'main', or 'starline' / 'gali' games, which have one result and one closing time.
  final String category;

  const MarketCard({super.key, required this.market, this.category = 'main'});

  @override
  Widget build(BuildContext context) {
    final marketId = int.tryParse('${market['id'] ?? 0}') ?? 0;
    final name = (market['name'] as String?) ?? '';
    final result = (market['result_display'] as String?) ?? '*** - ** - ***';
    final openTime = _fmtTime(market['open_time'] as String?);
    final closeTime = _fmtTime(market['close_time'] as String?);
    final isOpen = market['is_open_for_betting'] == true;
    final openSessionOpen = market['open_session_open'] != false;
    final closeSessionOpen = market['close_session_open'] != false;
    final side = category != 'main';

    return GestureDetector(
      onTap: () {
        if (!isOpen) {
          Get.dialog(
            AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              title: Row(
                children: [
                  const Icon(Icons.lock_clock_rounded, color: Color(0xFFB71C1C)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'market_closed_title'.tr,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              content: Text(
                '$name\n\n${'market_closed_msg'.tr}\n(${side ? '${'bids_close_at'.tr} $openTime' : '$openTime - $closeTime'})',
                style: const TextStyle(fontSize: 14, color: AppColors.text),
              ),
              actions: [
                TextButton(
                  onPressed: () => Get.back(),
                  child: const Text('OK', style: TextStyle(color: AppColors.primaryDeep, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          );
          return;
        }
        Get.toNamed(
          Routes.gameModes,
          arguments: {
            'marketId': marketId,
            'market': name,
            'openSessionOpen': openSessionOpen,
            'closeSessionOpen': closeSessionOpen,
            'category': category,
            'drawDate': '${market['draw_date'] ?? ''}',
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 12, 8, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w400, color: Colors.black),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    result,
                    style: const TextStyle(color: AppColors.primary, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (side)
                        _BidInfo(title: 'bids_close_at'.tr, time: openTime)
                      else ...[
                        SizedBox(width: 87, child: _BidInfo(title: 'open_bids'.tr, time: openTime)),
                        _BidInfo(title: 'close_bids'.tr, time: closeTime),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 92,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isOpen
                        ? 'betting_open'.tr
                        : 'market_close'.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isOpen ? AppColors.success : const Color(0xFF8B1A1A),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    width: 47,
                    height: 47,
                    decoration: BoxDecoration(
                      color: isOpen ? AppColors.primary : const Color(0xFFE0E0E0),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isOpen ? Icons.play_arrow_rounded : Icons.lock_outline_rounded,
                      color: isOpen ? const Color(0xFF5F6368) : const Color(0xFF8E8E8E),
                      size: isOpen ? 36 : 24,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('play_now'.tr, style: const TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.w400)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BidInfo extends StatelessWidget {
  final String title;
  final String time;

  const _BidInfo({required this.title, required this.time});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.black, fontSize: 14)),
        const SizedBox(height: 2),
        Text(time, style: const TextStyle(color: Colors.black, fontSize: 14)),
      ],
    );
  }
}
