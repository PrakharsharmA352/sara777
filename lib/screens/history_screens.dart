import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';

/// Shared dynamic history list scaffold backed by live API endpoints.
class _HistoryPage extends StatefulWidget {
  final String title;
  final IconData icon;
  final String endpoint;
  final Map<String, String>? query;
  final bool isBid;

  const _HistoryPage({
    required this.title,
    required this.icon,
    required this.endpoint,
    this.query,
    this.isBid = false,
  });

  @override
  State<_HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<_HistoryPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  late final Worker _balance;

  @override
  void initState() {
    super.initState();
    _load();
    // A changed balance usually means a request was approved or a bid settled.
    _balance = ever(Get.find<AppSession>().walletBalance, (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _balance.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    if (mounted && !quiet) setState(() => _loading = true);
    try {
      final data = await Get.find<AppSession>().api.get(widget.endpoint, query: widget.query);
      if (data is List) {
        _items = data.cast<Map<String, dynamic>>();
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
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
        backgroundColor: const Color(0xFFF6F6F6),
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: Get.back,
          ),
          title: Text(
            widget.title,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500),
          ),
        ),
        body: SafeArea(
          top: false,
          child: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _load,
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _items.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 140),
                          Center(
                            child: Column(
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primarySoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(widget.icon, size: 34, color: AppColors.primary),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'no_records_yet'.tr,
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(14),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => widget.isBid
                            ? _BidHistoryCard(item: _items[i])
                            : _WalletRequestCard(item: _items[i]),
                      ),
          ),
        ),
      ),
    );
  }
}

class _BidHistoryCard extends StatelessWidget {
  final Map<String, dynamic> item;
  const _BidHistoryCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final status = '${item['status'] ?? 'pending'}';
    final wonAmt = double.tryParse('${item['won_amount'] ?? 0}') ?? 0;
    final statusColor = status == 'won'
        ? AppColors.success
        : status == 'lost'
            ? AppColors.danger
            : AppColors.primaryDeep;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['session'] == 'full'
                      ? '${item['market_name'] ?? ''}'
                      : '${item['market_name'] ?? ''} (${item['session'] ?? ''})',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  '${'${item['mode_key'] ?? ''}'.tr} • ${item['number_val'] ?? ''}',
                  style: const TextStyle(fontSize: 13.5, color: Colors.black87),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item['bid_date'] ?? ''}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                wonAmt > 0 ? '+₹${item['won_amount']}' : '₹${item['points']}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: wonAmt > 0 ? AppColors.success : AppColors.primaryDeep,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(28),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WalletRequestCard extends StatelessWidget {
  final Map<String, dynamic> item;
  const _WalletRequestCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final status = '${item['status'] ?? 'pending'}';
    final statusColor = status == 'approved'
        ? AppColors.success
        : status == 'rejected'
            ? AppColors.danger
            : AppColors.primaryDeep;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item['method'] ?? ''}'.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                ),
                if (item['txn_ref'] != null || item['payout_detail'] != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    '${item['txn_ref'] ?? item['payout_detail']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: Colors.black87),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  '${item['created_at'] ?? ''}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${item['amount']}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withAlpha(28),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: statusColor),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class AddHistoryScreen extends StatelessWidget {
  const AddHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => _HistoryPage(
        title: 'add_history'.tr,
        icon: Icons.account_balance_wallet_rounded,
        endpoint: '/wallet/requests',
        query: const {'type': 'deposit'},
      );
}

class WithdrawHistoryScreen extends StatelessWidget {
  const WithdrawHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => _HistoryPage(
        title: 'withdraw_history'.tr,
        icon: Icons.atm_rounded,
        endpoint: '/wallet/requests',
        query: const {'type': 'withdraw'},
      );
}

class BidHistoryScreen extends StatelessWidget {
  const BidHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => _HistoryPage(
        title: 'bid_history'.tr,
        icon: Icons.gavel_rounded,
        endpoint: '/bids/history',
        isBid: true,
      );
}

class WinningHistoryScreen extends StatelessWidget {
  const WinningHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => _HistoryPage(
        title: 'winning_history'.tr,
        icon: Icons.emoji_events_rounded,
        endpoint: '/bids/history',
        query: const {'status': 'won'},
        isBid: true,
      );
}
