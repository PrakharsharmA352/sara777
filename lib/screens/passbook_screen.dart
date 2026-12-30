import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/routes.dart';
import '../app/theme.dart';
import '../controllers/app_session.dart';

/// PassBook / Wallet statement view backed by GET /api/v1/wallet/passbook.
class PassBookBody extends StatefulWidget {
  final bool showBackButton;
  const PassBookBody({super.key, this.showBackButton = false});

  @override
  State<PassBookBody> createState() => _PassBookBodyState();
}

class _PassBookBodyState extends State<PassBookBody> {
  bool _loading = true;
  List<Map<String, dynamic>> _txns = [];
  late final Worker _balance;

  @override
  void initState() {
    super.initState();
    _load();
    // Money approved in the admin panel, a bid or a win: the list has a new entry.
    _balance = ever(Get.find<AppSession>().walletBalance, (_) {
      if (!_loading) _load(quiet: true);
    });
  }

  @override
  void dispose() {
    _balance.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    final session = Get.find<AppSession>();
    if (mounted && !quiet) setState(() => _loading = true);
    try {
      final data = await session.api.get('/wallet/passbook');
      if (data is Map) {
        if (data['wallet_balance'] != null) {
          session.updateBalance(
            double.tryParse('${data['wallet_balance']}') ?? session.walletBalance.value,
          );
        }
        final list = data['transactions'];
        if (list is List) {
          _txns = list.cast<Map<String, dynamic>>();
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();
    final topPad = MediaQuery.paddingOf(context).top;
    final quickActions = <(Widget, String, VoidCallback)>[
      (
        const Icon(Icons.add, color: Colors.black87, size: 22),
        'add_fund'.tr,
        () => Get.toNamed(Routes.addFund)?.then((_) => _load()),
      ),
      (
        const Icon(Icons.account_balance_wallet_outlined, color: Colors.black87, size: 20),
        'withdraw'.tr,
        () => Get.toNamed(Routes.withdraw)?.then((_) => _load()),
      ),
      (
        Image.asset('assets/images/phonpe.png', width: 24, height: 24, fit: BoxFit.contain),
        'phonepe'.tr,
        () => Get.toNamed(Routes.withdraw)?.then((_) => _load()),
      ),
      (
        Image.asset('assets/images/paytm.png', width: 26, height: 26, fit: BoxFit.contain),
        'paytm'.tr,
        () => Get.toNamed(Routes.withdraw)?.then((_) => _load()),
      ),
      (
        Image.asset('assets/images/googlepay.png', width: 24, height: 24, fit: BoxFit.contain),
        'google_pay'.tr,
        () => Get.toNamed(Routes.withdraw)?.then((_) => _load()),
      ),
      (
        const Icon(Icons.account_balance_rounded, color: Color(0xFFB8913A), size: 22),
        'bank'.tr,
        () => Get.toNamed(Routes.bankDetails),
      ),
    ];

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(top: topPad),
          color: AppColors.primary,
          child: SizedBox(
            height: 54,
            child: Row(
              children: [
                if (showBackButton)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: Get.back,
                  )
                else
                  const SizedBox(width: 18),
                Text(
                  'transaction_details'.tr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(color: Color(0x1F000000), blurRadius: 8, offset: Offset(0, 3)),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: const BoxDecoration(
                                color: AppColors.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.account_balance_wallet_rounded,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'total_balance'.tr,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(color: Colors.black87, width: 1.5),
                                    ),
                                  ),
                                  child: Obx(() => Text(
                                        '₹${session.formatBalance()}',
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.black,
                                        ),
                                      )),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 76,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: quickActions.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (_, i) {
                              final item = quickActions[i];
                              return GestureDetector(
                                onTap: item.$3,
                                child: SizedBox(
                                  width: 62,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF6F6F6),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Center(child: item.$1),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        item.$2,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: Colors.black87,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'transactions'.tr,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                    )
                  else if (_txns.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.receipt_long_rounded, size: 42, color: AppColors.primary),
                          const SizedBox(height: 10),
                          Text(
                            'no_records_yet'.tr,
                            style: const TextStyle(
                              fontSize: 14.5,
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final t in _txns) ...[
                      _LedgerRowCard(txn: t),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool get showBackButton => widget.showBackButton;
}

class _LedgerRowCard extends StatelessWidget {
  final Map<String, dynamic> txn;
  const _LedgerRowCard({required this.txn});

  @override
  Widget build(BuildContext context) {
    final isCredit = txn['direction'] == 'credit';
    final amt = txn['amount'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: isCredit ? AppColors.success.withAlpha(30) : AppColors.danger.withAlpha(30),
            child: Icon(
              isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: isCredit ? AppColors.success : AppColors.danger,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${txn['remark'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  '${txn['created_at'] ?? ''}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${isCredit ? '+' : '-'}₹$amt',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: isCredit ? AppColors.success : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}

/// Standalone PassBook screen opened from Menu Drawer > PassBook.
class PassBookScreen extends StatelessWidget {
  const PassBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Color(0xFFF3F3F3),
        body: PassBookBody(showBackButton: true),
      ),
    );
  }
}
