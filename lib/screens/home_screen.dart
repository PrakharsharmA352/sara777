import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/support_helper.dart';
import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../controllers/home_controller.dart';
import 'games_list.dart';
import 'passbook_screen.dart';
import 'widgets.dart';

class HomeScreen extends GetView<HomeController> {
  const HomeScreen({super.key});

  static const _tabs = <(IconData, String)>[
    (FontAwesomeIcons.gavel, 'my_bids'),
    (FontAwesomeIcons.moneyCheck, 'passbook'),
    (FontAwesomeIcons.house, 'home'),
    (FontAwesomeIcons.buildingColumns, 'funds'),
    (FontAwesomeIcons.comments, 'support'),
  ];

  Future<void> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Exit App', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to exit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (shouldExit == true) {
      SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit(context);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: AppColors.primary,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Obx(() {
          final index = controller.tabIndex.value;
          return Scaffold(
            key: controller.scaffoldKey,
            backgroundColor: (index == 0 || index == 1 || index == 4) ? const Color(0xFFEEEEEE) : AppColors.bg,
            drawer: const _AppDrawer(),
            appBar: (index == 0 || index == 1 || index == 4)
                ? null
                : PreferredSize(
                    preferredSize: Size.fromHeight(topInset + 48),
                    child: Column(children: [
                      Container(height: topInset, color: AppColors.primary),
                      _HomeHeader(
                        onMenu: controller.openDrawer,
                        onBell: () => Get.toNamed(Routes.notifications),
                      ),
                    ]),
                  ),
            body: SafeArea(
              top: false,
              bottom: false,
              child: _buildBody(index),
            ),
            bottomNavigationBar: _BottomBar(
              tabs: _tabs,
              selected: index,
              onTap: (i) {
                if (i == 3) {
                  Get.toNamed(Routes.funds);
                } else if (i == 4) {
                  controller.changeTab(4);
                  SupportHelper.openSupportMessage();
                } else {
                  controller.changeTab(i);
                }
              },
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBody(int index) {
    if (index == 0) return const _MyBidsTab();
    if (index == 1) return const PassBookBody();
    if (index == 2) return const GamesList();
    if (index == 4) return const _SupportTab();
    final tab = _tabs[index];
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Illustration(icon: Icons.hourglass_empty_rounded, size: 150),
        const SizedBox(height: 20),
        Text(tab.$2.tr, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Text('coming_soon_content'.tr, style: const TextStyle(color: AppColors.textMuted)),
      ]),
    );
  }
}

class _MyBidsTab extends StatelessWidget {
  const _MyBidsTab();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CurvedHeader(title: 'my_bids'.tr, leftPadding: 56),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
            children: [
              FeatureCard(
                icon: FontAwesomeIcons.gavel,
                title: 'bid_history'.tr,
                subtitle: 'bid_history_sub'.tr,
                onTap: () => Get.toNamed(Routes.bidHistory),
              ),
              const SizedBox(height: 12),
              FeatureCard(
                icon: FontAwesomeIcons.gavel,
                title: 'winning_history'.tr,
                subtitle: 'winning_history_sub'.tr,
                onTap: () => Get.toNamed(Routes.winningHistory),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SupportTab extends StatelessWidget {
  const _SupportTab();

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();
    return Column(
      children: [
        CurvedHeader(title: 'support'.tr, leftPadding: 56),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 3)),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      color: AppColors.whatsapp,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white, size: 36),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'support_title'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'support_desc'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 14.5, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  Obx(() => Text(
                        '+91 ${session.whatsappSupport}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDeep,
                        ),
                      )),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => SupportHelper.openSupportMessage(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.whatsapp,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      icon: const FaIcon(FontAwesomeIcons.whatsapp, size: 20),
                      label: Text(
                        'chat_whatsapp'.tr,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => SupportHelper.openSupportMessage(preferSms: true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryDeep,
                        side: const BorderSide(color: AppColors.primary, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      icon: const Icon(Icons.sms_outlined, size: 20),
                      label: Text(
                        'send_sms'.tr,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Hamburger, logo, wallet pill and bell.
class _HomeHeader extends StatelessWidget {
  final VoidCallback onMenu;
  final VoidCallback onBell;
  const _HomeHeader({required this.onMenu, required this.onBell});

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();

    return Container(
      height: 48,
      color: AppColors.bg,
      padding: const EdgeInsets.only(left: 6, right: 10),
      child: Row(children: [
        IconButton(
          onPressed: onMenu,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          icon: const Icon(Icons.menu_rounded, size: 28, color: Colors.black),
        ),
        const SizedBox(width: 14),
        const SaraWordmark(fontSize: 22),
        const Spacer(),
        GestureDetector(
          onTap: () => Get.toNamed(Routes.passbook),
          child: Container(
            height: 37,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const FaIcon(FontAwesomeIcons.wallet, size: 17, color: Colors.white),
              const SizedBox(width: 8),
              Obx(() => Text(
                    session.formatBalance(),
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                  )),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: onBell,
          child: Container(
            width: 37,
            height: 37,
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: const Center(child: FaIcon(FontAwesomeIcons.bell, size: 19, color: Colors.white)),
          ),
        ),
      ]),
    );
  }
}

/// White bar with 4 icon tabs and a raised orange Home circle in the middle.
class _BottomBar extends StatelessWidget {
  final List<(IconData, String)> tabs;
  final int selected;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.tabs, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(0, -2))],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: List.generate(tabs.length, (i) {
                final isHome = i == 2;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(i),
                    child: Center(
                      child: isHome
                          ? Container(
                              width: 47,
                              height: 47,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 3))],
                              ),
                              child: Center(child: FaIcon(tabs[i].$1, size: 24, color: Colors.black)),
                            )
                          : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              FaIcon(tabs[i].$1, size: 22, color: Colors.black87),
                              const SizedBox(height: 6),
                              Text(tabs[i].$2.tr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black)),
                            ]),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      );
}

// App Drawer
class _AppDrawer extends StatelessWidget {
  const _AppDrawer();

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();
    final items = <(IconData, String, VoidCallback)>[
      (
      Icons.home_rounded,
      'home'.tr,
          () => Get.back(),
      ),
      (
      Icons.translate_rounded,
      'language_changes'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.language, arguments: 'settings');
      },
      ),
      (
      Icons.account_balance_wallet_rounded,
      'passbook'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.passbook);
      },
      ),
      (
      Icons.account_balance_rounded,
      'bank_details'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.bankDetails);
      },
      ),
      (
      Icons.play_circle_outline_rounded,
      'how_to_play'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.howToPlay);
      },
      ),
      (
      Icons.bar_chart_rounded,
      'chart'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.selectMarket);
      },
      ),
      (
      Icons.history_rounded,
      'bid_history'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.bidHistory);
      },
      ),
      (
      Icons.currency_rupee_rounded,
      'game_rate'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.gameRates);
      },
      ),
      (
      Icons.support_agent_rounded,
      'contact_us'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.contactUs);
      },
      ),
      (
      Icons.share_rounded,
      'share_friends'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.refer);
      },
      ),
      (
      Icons.lock_rounded,
      'change_password'.tr,
          () {
        Get.back();
        Get.toNamed(Routes.changePassword);
      },
      ),
      (
      Icons.power_settings_new_rounded,
      'logout'.tr,
          () => session.logout(),
      ),
    ];

    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(28),
        ),
      ),

      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              24,
              MediaQuery.of(context).padding.top + 28,
              24,
              24,
            ),
            decoration: const BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(28),
              ),
            ),

            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white24,
                  child: Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Obx(() => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.userName.value.isNotEmpty ? session.userName.value : 'player_one'.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const SizedBox(height: 2),

                      Text(
                        session.userMobile.value.isNotEmpty ? '+91 ${session.userMobile.value}' : '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          Get.back();
                          Get.toNamed(Routes.profile);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white70),
                          ),
                          child: Text(
                            'my_profile'.tr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
              children: [
                for (var i = 0; i < items.length; i++)
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    leading: CircleAvatar(
                      radius: 17,
                      backgroundColor: AppColors.primary,
                      child: Icon(
                        items[i].$1,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                    title: Text(
                      items[i].$2,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: AppColors.text,
                      ),
                    ),
                    onTap: items[i].$3,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
