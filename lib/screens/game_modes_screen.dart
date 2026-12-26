import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import 'game_bid_screen.dart';

class _GameMode {
  final String titleKey;
  final String imageAsset;
  final GameBidKind kind;

  const _GameMode(this.titleKey, this.imageAsset, this.kind);
}

class GameModesScreen extends StatelessWidget {
  const GameModesScreen({super.key});

  static const List<_GameMode> _mainModes = [
    _GameMode('single_digits', 'assets/images/games/singledigit.jpg', GameBidKind.standard),
    _GameMode('single_digits_bulk', 'assets/images/games/singledigitbulk.jpg', GameBidKind.bulk),
    _GameMode('jodi', 'assets/images/games/jodi.jpg', GameBidKind.standard),
    _GameMode('jodi_bulk', 'assets/images/games/jodibulk.jpg', GameBidKind.bulk),
    _GameMode('single_pana', 'assets/images/games/singlepana.jpg', GameBidKind.standard),
    _GameMode('single_pana_bulk', 'assets/images/games/singlepanabulk.jpg', GameBidKind.bulk),
    _GameMode('double_pana', 'assets/images/games/doublepana.jpg', GameBidKind.standard),
    _GameMode('double_pana_bulk', 'assets/images/games/doublepanabulk.jpg', GameBidKind.bulk),
    _GameMode('sp_motor', 'assets/images/games/spmotor.jpg', GameBidKind.standard),
    _GameMode('dp_motor', 'assets/images/games/dpmotor.jpg', GameBidKind.standard),
    _GameMode('sp_dp_tp', 'assets/images/games/spdptpp.png', GameBidKind.spdptp),
    _GameMode('triple_paana', 'assets/images/games/triplepana.jpg', GameBidKind.standard),
    _GameMode('red_jodi', 'assets/images/games/redjodi.png', GameBidKind.standard),
    _GameMode('two_digit_pana', 'assets/images/games/twodigitpana.png', GameBidKind.standard),
    _GameMode('half_sangam', 'assets/images/games/halfsangam.png', GameBidKind.sangam),
    _GameMode('full_sangam', 'assets/images/games/fullsangam.jpg', GameBidKind.sangam),
    _GameMode('family_pana', 'assets/images/games/familypana.png', GameBidKind.standard),
    _GameMode('jodi_family', 'assets/images/games/jodifamily.png', GameBidKind.standard),
  ];

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    final int marketId = args is Map ? (args['marketId'] as int?) ?? 0 : 0;
    final String title = args is Map
        ? (args['market'] as String?) ?? 'game'.tr
        : (args as String?) ?? 'game'.tr;
    final bool openSessionOpen = args is Map ? (args['openSessionOpen'] != false) : true;
    final bool closeSessionOpen = args is Map ? (args['closeSessionOpen'] != false) : true;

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
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: GridView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: _mainModes.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, index) {
              final mode = _mainModes[index];
              return _ModeCard(
                marketId: marketId,
                market: title,
                mode: mode,
                openSessionOpen: openSessionOpen,
                closeSessionOpen: closeSessionOpen,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final int marketId;
  final String market;
  final _GameMode mode;
  final bool openSessionOpen;
  final bool closeSessionOpen;

  const _ModeCard({
    required this.marketId,
    required this.market,
    required this.mode,
    required this.openSessionOpen,
    required this.closeSessionOpen,
  });

  static const _openRequiredModes = {
    'jodi',
    'jodi_bulk',
    'red_jodi',
    'jodi_family',
    'half_sangam',
    'full_sangam',
  };

  @override
  Widget build(BuildContext context) {
    final blockedByOpenClose = !openSessionOpen && _openRequiredModes.contains(mode.titleKey);
    return Material(
      color: const Color(0xFFEDEDED),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          if (!closeSessionOpen) {
            Get.snackbar('market_closed_title'.tr, 'market_closed_msg'.tr, snackPosition: SnackPosition.BOTTOM);
            return;
          }
          if (blockedByOpenClose) {
            Get.snackbar('market_closed_title'.tr, 'open_session_closed_msg'.tr, snackPosition: SnackPosition.BOTTOM);
            return;
          }
          Get.toNamed(
            Routes.gameBid,
            arguments: {
              'marketId': marketId,
              'market': market,
              'modeKey': mode.titleKey,
              'kind': mode.kind,
              'openSessionOpen': openSessionOpen,
              'closeSessionOpen': closeSessionOpen,
            },
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    mode.imageAsset,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                mode.titleKey.tr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
