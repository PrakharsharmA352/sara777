import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/dashboard_cards.dart';

/// Full user profile, bank/UPI details, actions, and all 7 history tables (matches userviews.php).
class UserDetailScreen extends StatefulWidget {
  final int userId;
  final VoidCallback onBack;

  const UserDetailScreen({
    super.key,
    required this.userId,
    required this.onBack,
  });

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen> {
  bool _loading = true;
  String? _error;

  Map<String, dynamic> _user = const {};
  Map<String, dynamic>? _bank;
  Map<String, dynamic> _summary = const {};
  List<Map<String, dynamic>> _adminCredits = [];
  List<Map<String, dynamic>> _adminDebits = [];
  List<Map<String, dynamic>> _deposits = [];
  List<Map<String, dynamic>> _withdraws = [];
  List<Map<String, dynamic>> _bids = [];
  List<Map<String, dynamic>> _winnings = [];
  List<Map<String, dynamic>> _transactions = [];

  int _txTab = 0; // 0: All, 1: Credit, 2: Debit

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await AdminApi.instance.get('/admin/users/${widget.userId}');
      if (data is Map && mounted) {
        setState(() {
          _user = Map<String, dynamic>.from((data['user'] as Map?) ?? {});
          _bank = data['bank'] is Map ? Map<String, dynamic>.from(data['bank'] as Map) : null;
          _summary = Map<String, dynamic>.from((data['summary'] as Map?) ?? {});
          _adminCredits = ((data['admin_credits'] as List?) ?? []).cast<Map<String, dynamic>>();
          _adminDebits = ((data['admin_debits'] as List?) ?? []).cast<Map<String, dynamic>>();
          _deposits = ((data['deposit_requests'] as List?) ?? []).cast<Map<String, dynamic>>();
          _withdraws = ((data['withdraw_requests'] as List?) ?? []).cast<Map<String, dynamic>>();
          _bids = ((data['bids'] as List?) ?? []).cast<Map<String, dynamic>>();
          _winnings = ((data['winnings'] as List?) ?? []).cast<Map<String, dynamic>>();
          _transactions = ((data['transactions'] as List?) ?? []).cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(String field) async {
    try {
      await AdminApi.instance.patch('/admin/users/${widget.userId}/toggle', {'field': field});
      await _load();
      _toast('User status updated');
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _openFundDialog(String direction) async {
    final amtCtrl = TextEditingController();
    final remarkCtrl = TextEditingController(
      text: direction == 'credit' ? 'Admin deposit' : 'Admin withdraw',
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(direction == 'credit' ? 'Add Money (Credit)' : 'Withdraw Money (Debit)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amtCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (₹)', isDense: true),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: remarkCtrl,
              decoration: const InputDecoration(labelText: 'Remark', isDense: true),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          ElevatedButton(
            onPressed: () async {
              final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
              if (amt <= 0) {
                _toast('Enter a valid positive amount');
                return;
              }
              Navigator.of(ctx).pop();
              try {
                await AdminApi.instance.post('/admin/users/${widget.userId}/adjust-balance', {
                  'direction': direction,
                  'amount': amt,
                  'remark': remarkCtrl.text.trim(),
                });
                _toast(direction == 'credit' ? 'Money added successfully' : 'Money deducted successfully');
                _load();
              } catch (e) {
                _toast('$e');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: direction == 'credit' ? AppColors.success : AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  Future<void> _openPasswordDialog() async {
    final passCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Password Manage'),
        content: TextField(
          controller: passCtrl,
          decoration: const InputDecoration(labelText: 'New Password (min 4 chars)', isDense: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
          ElevatedButton(
            onPressed: () async {
              final np = passCtrl.text.trim();
              if (np.length < 4) {
                _toast('Password must be at least 4 characters');
                return;
              }
              Navigator.of(ctx).pop();
              try {
                await AdminApi.instance.post('/admin/users/${widget.userId}/change-password', {
                  'new_password': np,
                });
                _toast('User password updated');
              } catch (e) {
                _toast('$e');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Back to User List',
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back, size: 20),
                ),
                const Text('USER DETAILS', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded, size: 20)),
                const Text('User Management  /  User Details', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading)
          Container(
            decoration: skoteCardDecoration(),
            padding: const EdgeInsets.all(40),
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Container(
            decoration: skoteCardDecoration(),
            padding: const EdgeInsets.all(24),
            child: Text('Error loading user details: $_error', style: const TextStyle(color: AppColors.danger)),
          )
        else ...[
          _buildTopProfileCard(),
          const SizedBox(height: 18),
          _buildSummaryButtons(),
          const SizedBox(height: 18),
          _buildPersonalInfoCard(),
          const SizedBox(height: 18),
          _buildPaymentInfoCard(),
          const SizedBox(height: 18),
          _buildSimpleAmountTable('Fund Credit (Admin)', _adminCredits, isCredit: true),
          const SizedBox(height: 18),
          _buildSimpleAmountTable('Fund Debit (Admin)', _adminDebits, isCredit: false),
          const SizedBox(height: 18),
          _buildRequestsTable('Add Fund Request (UPI)', _deposits, isDeposit: true),
          const SizedBox(height: 18),
          _buildRequestsTable('Withdraw Fund', _withdraws, isDeposit: false),
          const SizedBox(height: 18),
          _buildBidsTable('Bid History', _bids, winningOnly: false),
          const SizedBox(height: 18),
          _buildTransactionsCard(),
          const SizedBox(height: 18),
          _buildBidsTable('Winning History Report', _winnings, winningOnly: true),
        ],
      ],
    );
  }

  Widget _buildTopProfileCard() {
    final isNarrow = MediaQuery.of(context).size.width < 650;
    final name = '${_user['name'] ?? ''}';
    final mobile = '${_user['mobile'] ?? ''}';
    final isActive = _user['is_active'] == 1 || _user['is_active'] == true;
    final canBet = _user['can_bet'] == 1 || _user['can_bet'] == true;
    final balance = '${_user['wallet_balance'] ?? 0}';
    final bannerHeight = isNarrow ? 155.0 : 145.0;

    return Container(
      decoration: skoteCardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            children: [
              Container(
                width: double.infinity,
                constraints: BoxConstraints(minHeight: bannerHeight),
                color: AppColors.softPrimary,
                padding: const EdgeInsets.all(20),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(mobile, style: const TextStyle(color: AppColors.primary, fontSize: 14)),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => openExternalUrl('tel:+91$mobile'),
                              child: const Icon(Icons.phone_android_rounded, size: 17, color: AppColors.primary),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => openExternalUrl('https://wa.me/91$mobile'),
                              child: const Icon(Icons.chat_rounded, size: 17, color: AppColors.whatsappGreen),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _pillToggleRow('Active :', isActive, () => _toggle('is_active')),
                        const SizedBox(height: 8),
                        _pillToggleRow('Betting :', canBet, () => _toggle('can_bet')),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, isNarrow ? 44 : 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SizedBox(width: isNarrow ? 0 : 110),
                        Expanded(
                          child: Wrap(
                            spacing: 24,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Security Password', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                                  SizedBox(height: 2),
                                  Text('••••••', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                ],
                              ),
                              ElevatedButton(
                                onPressed: _openPasswordDialog,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                ),
                                child: const Text('Change'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Divider(),
                    const SizedBox(height: 12),
                    const Text('Available Balance', style: TextStyle(fontSize: 13.5, color: AppColors.textMuted)),
                    const SizedBox(height: 4),
                    Text('₹$balance', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: () => _openFundDialog('credit'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              child: const Text('Add Money', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: ElevatedButton(
                              onPressed: () => _openFundDialog('debit'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.danger,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              child: const Text('Withdraw', style: TextStyle(fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 20,
            top: bannerHeight - 36,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFEFF2F7), width: 1),
              ),
              child: const CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.softPrimary,
                backgroundImage: AssetImage('assets/images/avatar-1.jpg'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pillToggleRow(String label, bool active, VoidCallback onTap) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textDark)),
        const SizedBox(width: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: active ? AppColors.success : AppColors.danger,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              active ? 'Yes' : 'No',
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryButtons() {
    final items = [
      ('Total Deposit : ₹${_summary['total_deposit'] ?? 0}', AppColors.success),
      ('Total Withdraw : ₹${_summary['total_withdraw'] ?? 0}', AppColors.danger),
      ('Total Bid : ₹${_summary['total_bid'] ?? 0}', const Color(0xFF50A5F1)),
      ('Total Winning : ₹${_summary['total_winning'] ?? 0}', const Color(0xFFF1B44C)),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      children: items
          .map((e) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: e.$2, borderRadius: BorderRadius.circular(4)),
                child: Text(e.$1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
              ))
          .toList(),
    );
  }

  Widget _buildPersonalInfoCard() {
    final mobile = '${_user['mobile'] ?? ''}';
    return _infoCard('Personal Information', [
      ('Full Name', '${_user['name'] ?? '-'}'),
      ('Email', '${_user['email'] ?? '-'}'),
      ('Mobile', mobile),
      ('Referral Code', '${_user['referral_code'] ?? '-'}'),
      ('Creation Date', '${_user['created_at'] ?? '-'}'),
      ('Last Login', '${_user['last_login_at'] ?? '-'}'),
    ]);
  }

  Widget _buildPaymentInfoCard() {
    final b = _bank ?? const {};
    return _infoCard('Payment Information', [
      ('Bank Name', '${b['bank_name'] ?? '-'}'),
      ('A/c Holder Name', '${b['holder_name'] ?? '-'}'),
      ('A/c Number', '${b['account_number'] ?? '-'}'),
      ('IFSC Code', '${b['ifsc_code'] ?? '-'}'),
      ('PhonePe No.', '${b['phonepe_number'] ?? '-'}'),
      ('Google Pay No.', '${b['gpay_number'] ?? '-'}'),
      ('Paytm No.', '${b['paytm_number'] ?? '-'}'),
    ]);
  }

  Widget _infoCard(String title, List<(String, String)> pairs) {
    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCol = constraints.maxWidth >= 600;
              final itemW = twoCol ? (constraints.maxWidth - 24) / 2 : constraints.maxWidth;
              return Wrap(
                spacing: 24,
                runSpacing: 0,
                children: pairs
                    .map((p) => SizedBox(
                          width: itemW,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: AppColors.borderLight)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text('${p.$1} :',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: SelectableText(p.$2, style: const TextStyle(fontSize: 13)),
                                ),
                              ],
                            ),
                          ),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleAmountTable(String title, List<Map<String, dynamic>> rows, {required bool isCredit}) {
    final total = rows.fold<double>(0, (s, r) => s + (double.tryParse('${r['amount'] ?? 0}') ?? 0));
    return _tableCard(
      '$title (${rows.length})  —  Total: ₹${total.toStringAsFixed(0)}',
      ['#', 'Amount', 'Remark', 'Date', 'Status'],
      rows
          .map((r) => [
                Text('${r['id']}', style: const TextStyle(fontSize: 12.5)),
                Text('₹${r['amount'] ?? 0}',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isCredit ? AppColors.success : AppColors.danger)),
                Text('${r['remark'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                Text('${r['created_at'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                Text(isCredit ? 'Credited' : 'Debited',
                    style: TextStyle(fontSize: 12, color: isCredit ? AppColors.success : AppColors.danger)),
              ])
          .toList(),
    );
  }

  Widget _buildRequestsTable(String title, List<Map<String, dynamic>> rows, {required bool isDeposit}) {
    return _tableCard(
      '$title (${rows.length})',
      ['#', 'Method', 'Amount', isDeposit ? 'UTR / Ref' : 'Payout Detail', 'Date', 'Status'],
      rows
          .map((r) => [
                Text('${r['id']}', style: const TextStyle(fontSize: 12.5)),
                Text('${r['method'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                Text('₹${r['amount'] ?? 0}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                Text('${(isDeposit ? r['txn_ref'] : r['payout_detail']) ?? '-'}',
                    style: const TextStyle(fontSize: 12.5)),
                Text('${r['created_at'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                _statusBadge('${r['status'] ?? 'pending'}'),
              ])
          .toList(),
    );
  }

  Widget _buildBidsTable(String title, List<Map<String, dynamic>> rows, {required bool winningOnly}) {
    return _tableCard(
      '$title (${rows.length})',
      ['#', 'Game Name', 'Game Type', 'Session', 'Number', 'Points', if (winningOnly) 'Won Point', 'Status', 'Date'],
      rows
          .map((b) => [
                Text('${b['id']}', style: const TextStyle(fontSize: 12.5)),
                Text('${b['market_name'] ?? ''}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
                Text('${b['mode_key'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                Text('${b['session'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                Text('${b['number_val'] ?? ''}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                Text('₹${b['points'] ?? 0}', style: const TextStyle(fontSize: 12.5)),
                if (winningOnly)
                  Text('₹${b['won_amount'] ?? 0}',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.success)),
                _statusBadge('${b['status'] ?? 'pending'}'),
                Text('${b['bid_date'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
              ])
          .toList(),
    );
  }

  Widget _buildTransactionsCard() {
    final filtered = _transactions.where((t) {
      if (_txTab == 1) return t['direction'] == 'credit';
      if (_txTab == 2) return t['direction'] == 'debit';
      return true;
    }).toList();

    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Wallet Transaction History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _tabChip('All', 0),
                  const SizedBox(width: 6),
                  _tabChip('Credit', 1),
                  const SizedBox(width: 6),
                  _tabChip('Debit', 2),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildDataTable(
            ['#', 'Type', 'Source', 'Amount', 'Balance After', 'Remark', 'Date'],
            filtered
                .map((t) {
                  final isCr = t['direction'] == 'credit';
                  return [
                    Text('${t['id']}', style: const TextStyle(fontSize: 12.5)),
                    Text(isCr ? 'CREDIT' : 'DEBIT',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isCr ? AppColors.success : AppColors.danger)),
                    Text('${t['source'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                    Text('${isCr ? '+' : '-'}₹${t['amount'] ?? 0}',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isCr ? AppColors.success : AppColors.danger)),
                    Text('₹${t['balance_after'] ?? 0}', style: const TextStyle(fontSize: 12.5)),
                    Text('${t['remark'] ?? ''}', style: const TextStyle(fontSize: 12.5)),
                    Text('${t['created_at'] ?? ''}', style: const TextStyle(fontSize: 12)),
                  ];
                })
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _tabChip(String label, int idx) {
    final selected = _txTab == idx;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 12, color: selected ? Colors.white : AppColors.textDark)),
      selected: selected,
      selectedColor: AppColors.primary,
      onSelected: (_) => setState(() => _txTab = idx),
    );
  }

  Widget _tableCard(String title, List<String> headers, List<List<Widget>> rows) {
    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          _buildDataTable(headers, rows),
        ],
      ),
    );
  }

  Widget _buildDataTable(List<String> headers, List<List<Widget>> rows) {
    if (rows.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Text('No records found.', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 700),
        child: Table(
          border: TableBorder.all(color: AppColors.borderLight, width: 1),
          children: [
            TableRow(
              decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
              children: headers
                  .map((h) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                        child: Text(h, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ))
                  .toList(),
            ),
            ...rows.map((cells) => TableRow(
                  children: cells
                      .map((w) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            child: w,
                          ))
                      .toList(),
                )),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    final s = status.toLowerCase();
    final c = (s == 'approved' || s == 'won' || s == 'success')
        ? AppColors.success
        : (s == 'rejected' || s == 'lost' || s == 'reverted')
            ? AppColors.danger
            : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(10)),
      child: Text(s, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
    );
  }
}
