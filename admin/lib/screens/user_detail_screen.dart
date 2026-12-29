import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/skote_kit.dart';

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

  Future<void> _logoutUser() async {
    final ok = await skConfirm(context,
        title: 'Logout Now',
        message: 'Log ${_user['name']} out of the app? They can log in again.',
        color: AppColors.danger);
    if (!ok) return;
    try {
      await AdminApi.instance.post('/admin/users/${widget.userId}/logout');
      _toast('User logged out');
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _deleteUser() async {
    final balance = double.tryParse('${_user['wallet_balance'] ?? 0}') ?? 0;
    final ok = await skConfirm(
      context,
      title: 'Delete Account',
      message: 'Are you sure you want to delete the account of ${_user['name']}? They will not be able to log in, '
          'and this cannot be undone from the panel. Their old bids stay in the reports.'
          '${balance > 0 ? '\n\nTheir wallet still has ₹${fmtNum(balance)}.' : ''}',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await AdminApi.instance.delete('/admin/users/${widget.userId}');
      _toast('User deleted');
      widget.onBack();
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
    if (_loading) return const SkLoadingCard();
    if (_error != null) {
      return SkCard(
        child: Text('Error loading user details: $_error', style: const TextStyle(color: AppColors.danger)),
      );
    }

    final phone = isPhone(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkPageTitle(title: 'User Details', parent: 'User Management', current: 'User Details', onParent: widget.onBack),
        if (phone) ...[
          _buildProfileCard(),
          const SizedBox(height: kGap),
          _buildPersonalCard(),
        ] else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 312, child: _buildProfileCard()),
                const SizedBox(width: kGap),
                Expanded(flex: 646, child: _buildPersonalCard()),
              ],
            ),
          ),
        const SizedBox(height: kGap),
        _buildPaymentCard(),
        const SizedBox(height: kGap),
        _buildFunds('Fund Credit (Admin)', _adminCredits, status: 'Credited', totalColor: AppColors.creditGreen),
        const SizedBox(height: kGap),
        _buildFunds('Fund Debit (Admin)', _adminDebits,
            status: 'Debited', totalColor: AppColors.debitRed, inset: 12, dateLabel: 'Request Date'),
        const SizedBox(height: kGap),
        _buildFunds('Add Fund Request (UPI)', _deposits, remarkKey: 'txn_ref'),
        const SizedBox(height: kGap),
        _buildFunds('Withdraw Fund', _withdraws, remarkKey: 'payout_detail', inset: 12, dateLabel: 'Request Date'),
        const SizedBox(height: kGap),
        _buildBids('Bid History', _bids),
        const SizedBox(height: kGap),
        _buildTransactions(),
        const SizedBox(height: kGap),
        _buildBids('Winning History Report', _winnings, won: true),
      ],
    );
  }

  bool _on(String key) => _user[key] == 1 || _user[key] == true;

  Widget _buildProfileCard() {
    final mobile = '${_user['mobile'] ?? ''}';
    final phone = isPhone(context);
    return Container(
      decoration: skoteCardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: phone ? 233 : 253,
            color: AppColors.softPrimary,
            padding: const EdgeInsets.fromLTRB(16, 13, 13, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3, right: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_user['name'] ?? ''}',
                          style: const TextStyle(
                              color: AppColors.primary, fontSize: 16.25, height: 1.2, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 8),
                        Text(mobile, style: const TextStyle(color: AppColors.primary, fontSize: 13, height: 1.5)),
                        _contactIcons(mobile),
                      ],
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _statusRow('Active : ', _on('is_active'), () => _toggle('is_active')),
                    const SizedBox(height: 34),
                    _statusRow('Betting : ', _on('can_bet'), () => _toggle('can_bet')),
                    const SizedBox(height: 34),
                    Flex(
                      direction: phone ? Axis.horizontal : Axis.vertical,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: phone ? CrossAxisAlignment.center : CrossAxisAlignment.end,
                      children: [
                        const Text('Delete Account ', style: TextStyle(fontSize: 13, height: 1.5)),
                        _pill('Delete', AppColors.danger, _deleteUser),
                      ],
                    ),
                    const SizedBox(height: 34),
                    const Text('Logout Status :', style: TextStyle(fontSize: 13, height: 1.5)),
                    _pill('Logout Now', AppColors.success, _logoutUser),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, phone ? 94 : 24, 17, 21),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!phone) const Spacer(flex: 98),
                Expanded(
                  flex: 98,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Security Password',
                          style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textMuted)),
                      _password(const TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                SkButton('Change', onPressed: _openPasswordDialog),
                if (phone) const Spacer(flex: 50),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 21, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Available Balance',
                    style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.textMuted)),
                const SizedBox(height: 8),
                Text(fmtNum(_user['wallet_balance']),
                    style: const TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w500)),
                const SizedBox(height: 25),
                if (phone) ...[
                  _fundButton('Add Money', AppColors.success, 'credit'),
                  const SizedBox(height: 16),
                  _fundButton('Withdraw', AppColors.danger, 'debit'),
                ] else
                  Row(children: [
                    Expanded(child: _fundButton('Add Money', AppColors.success, 'credit')),
                    const SizedBox(width: kGap),
                    Expanded(child: _fundButton('Withdraw', AppColors.danger, 'debit')),
                  ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fundButton(String label, Color color, String direction) =>
      SkButton(label, size: SkSize.small, block: true, color: color, onPressed: () => _openFundDialog(direction));

  /// Readable once the player has signed in, or had a password set here, since the server began keeping a copy.
  Widget _password(TextStyle style) {
    final password = _user['password'] as String?;
    return password != null
        ? SelectableText(password, style: style)
        : Tooltip(message: 'Shows after this user logs in again', child: Text('••••••', style: style));
  }

  /// Keeps the card's columns readable on a phone by letting them scroll sideways.
  Widget _wide(double width, Widget child) => isPhone(context)
      ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: SizedBox(width: width, child: child))
      : child;

  Widget _contactIcons(String mobile) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => openExternalUrl('tel:+91$mobile'),
            child: const Icon(Icons.phone_android, size: 14, color: AppColors.primary),
          ),
          const SizedBox(width: 3),
          InkWell(
            onTap: () => openExternalUrl('https://wa.me/91$mobile'),
            child: const Icon(Bx.whatsapp, size: 14, color: AppColors.primary),
          ),
        ],
      );

  Widget _statusRow(String label, bool on, VoidCallback onTap) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, height: 1.5)),
          _pill(on ? 'Yes' : 'No', on ? AppColors.success : AppColors.danger, onTap),
        ],
      );

  Widget _pill(String text, Color color, VoidCallback? onTap) {
    final pill = InkWell(
      onTap: onTap,
      child: Container(
        height: 18.5,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
        child: Center(
          widthFactor: 1,
          child: Text(text,
              style: const TextStyle(fontSize: 12, height: 1.2, fontWeight: FontWeight.w500, color: Colors.white)),
        ),
      ),
    );
    return onTap != null ? pill : Tooltip(message: kUnavailable, child: Opacity(opacity: 0.65, child: pill));
  }

  static const _line = BorderSide(color: AppColors.borderLight);

  /// Borderless label/value rows with a rule above each.
  Widget _infoRows(List<List<(String, Widget)>> rows, List<int> flex) => Column(
        children: [
          for (final row in rows)
            Container(
              constraints: const BoxConstraints(minHeight: 33.5),
              padding: const EdgeInsets.symmetric(horizontal: 7),
              decoration: const BoxDecoration(border: Border(top: _line)),
              child: Row(
                children: [
                  for (final (i, cell) in row.indexed)
                    Expanded(
                      flex: flex[i],
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('${cell.$1} : ',
                              style: const TextStyle(fontSize: 13, height: 1.5, fontWeight: FontWeight.w600)),
                          cell.$2,
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      );

  Widget _value(Object? v) => SelectableText('${v ?? ''}', style: const TextStyle(fontSize: 13, height: 1.5));

  Widget _buildPersonalCard() {
    final mobile = '${_user['mobile'] ?? ''}';
    TableRow row(String a, Widget b, String c, Widget d) {
      Widget cell(Widget child) => Padding(padding: const EdgeInsets.fromLTRB(7, 7, 4, 7), child: child);
      Widget head(String t) =>
          cell(Text('$t :', style: const TextStyle(fontSize: 13, height: 1.5, fontWeight: FontWeight.w600)));
      return TableRow(
        decoration: const BoxDecoration(border: Border(top: _line)),
        children: [head(a), cell(b), head(c), cell(d)],
      );
    }

    Widget total(String label, String key, Color color) => Container(
          height: 26.5,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('$label : ${fmtNum(_summary[key])}',
                style: const TextStyle(fontSize: 11.375, height: 1.3, color: Colors.white)),
          ),
        );

    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkCardTitle('Personal Information'),
          const SizedBox(height: 24),
          _wide(
            560,
            Table(
              columnWidths: const {
                0: FlexColumnWidth(142),
                1: FlexColumnWidth(175),
                2: FlexColumnWidth(108),
                3: FlexColumnWidth(182),
              },
              children: [
                row('Full Name', _value(_user['name']), 'Email', _value(_user['email'])),
                row(
                  'Mobile',
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [_value(mobile), _contactIcons(mobile)],
                  ),
                  'Password',
                  _password(const TextStyle(fontSize: 13, height: 1.5)),
                ),
                row('Creation Date', _value(fmtDateTime(_user['created_at'], separator: ' ')), 'Last Login',
                    _value(fmtDateTime(_user['last_login_at'], separator: ' '))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final pair in isPhone(context)
              ? const [
                  [0, 1],
                  [2, 3]
                ]
              : const [
                  [0, 1, 2, 3]
                ]) ...[
            if (pair.first > 0) const SizedBox(height: 8),
            Row(children: [
              for (final i in pair) ...[
                if (i > pair.first) SizedBox(width: isPhone(context) ? 8 : kGap),
                Expanded(
                  child: total(
                    const ['Total Deposit', 'Total Withdraw', 'Total Bid', 'Total Winning'][i],
                    const ['total_deposit', 'total_withdraw', 'total_bid', 'total_winning'][i],
                    const [AppColors.success, AppColors.danger, AppColors.info, AppColors.warning][i],
                  ),
                ),
              ],
            ]),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentCard() {
    final b = _bank ?? const {};
    return SkCard(
      title: 'Payment Information',
      titleGap: 24,
      child: _wide(
          480,
          _infoRows([
            [
              ('Bank Name', _value(b['bank_name'])),
              ('Branch Address', _value('')),
              ('Referral Code', _value(_user['referral_code']))
            ],
            [
              ('A/c Holder Name', _value(b['holder_name'])),
              ('A/c Number', _value(b['account_number'])),
              ('IFSC Code', _value(b['ifsc_code'])),
            ],
            [
              ('PhonePe No.', _value(b['phonepe_number'])),
              ('Google Pay No.', _value(b['gpay_number'])),
              ('Paytm No.', _value(b['paytm_number'])),
            ],
          ], const [
            358,
            338,
            246
          ])),
    );
  }

  Widget _buildFunds(
    String title,
    List<Map<String, dynamic>> rows, {
    String remarkKey = 'remark',
    String? status,
    Color? totalColor,
    double inset = 0,
    String dateLabel = 'Date',
  }) {
    final total = rows.fold<double>(0, (s, r) => s + (double.tryParse('${r['amount'] ?? 0}') ?? 0));
    return SkCard(
      title: title,
      inset: inset,
      bottom: 22,
      child: SkDataTable(
        headers: ['#', 'Request Amount', 'Remark', dateLabel, 'Time', 'Status'],
        footer: totalColor == null ? null : SkFooter(totalColor, 'Total : ${fmtNum(total)}'),
        rows: [
          for (final (i, r) in rows.indexed)
            [
              '${i + 1}',
              fmtNum(r['amount']),
              '${r[remarkKey] ?? ''}',
              SkCell.text(fmtDayCell(context, r['created_at']), r['created_at']),
              SkCell.text(fmtTime(r['created_at']), '${r['created_at'] ?? ''}'.split(' ').last),
              status != null ? SkBadge(status, AppColors.success) : SkBadge.request(r['status']),
            ],
        ],
      ),
    );
  }

  Widget _buildBids(String title, List<Map<String, dynamic>> rows, {bool won = false}) {
    return SkCard(
      title: title,
      inset: 12,
      bottom: 22,
      child: SkDataTable(
        minWidth: 900,
        headers: [
          '#',
          'Game Name',
          'Game Type',
          'Session',
          won ? 'Digits' : 'Open Digit',
          'Close Digits',
          won ? 'Panna' : 'Open Panna',
          'Close Panna',
          won ? 'Added Point' : 'Points',
          won ? 'Won Point' : 'Status',
          'Date',
          'Time',
        ],
        rows: [
          for (final (i, b) in rows.indexed)
            [
              '${i + 1}',
              '${b['market_name'] ?? ''}',
              fmtMode(b['mode_key']),
              b['session'] == 'full' ? '' : fmtMode(b['session']),
              ...bidNumberCells(b),
              fmtNum(b['points']),
              won
                  ? fmtNum(b['won_amount'])
                  : switch ('${b['status']}') {
                      'won' => 'Win',
                      'lost' => 'Loss',
                      'reverted' => 'Reverted',
                      _ => '-',
                    },
              SkCell.text(fmtDayCell(context, b['bid_date']), b['bid_date']),
              SkCell.text(fmtTime(b['created_at']), '${b['created_at'] ?? ''}'.split(' ').last),
            ],
        ],
      ),
    );
  }

  Widget _buildTransactions() {
    const directions = [null, 'credit', 'debit'];
    final wanted = directions[_txTab];
    final rows = _transactions.where((t) => wanted == null || t['direction'] == wanted).toList();
    return SkCard(
      title: 'Wallet Transaction History',
      inset: 12,
      titleGap: 5,
      bottom: 38,
      child: Column(
        children: [
          Row(children: [
            for (final (i, label) in const ['All', 'Credit', 'Debit'].indexed)
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _txTab = i),
                  child: Container(
                    height: 35.5,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: i == _txTab ? AppColors.primary : AppColors.borderLight,
                          width: i == _txTab ? 2 : 1,
                        ),
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: i == _txTab ? AppColors.primary : AppColors.textDark,
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: SkDataTable(
              key: ValueKey(_txTab),
              headers: const ['#', 'Amount', 'Remark', 'Date', 'Time'],
              rows: [
                for (final (i, t) in rows.indexed)
                  [
                    '${i + 1}',
                    SkCell(
                      Text(
                        '${t['direction'] == 'credit' ? '+' : '-'} ${fmtNum(t['amount'])}',
                        style: TextStyle(
                          fontSize: 13,
                          color: t['direction'] == 'credit' ? AppColors.success : AppColors.danger,
                        ),
                      ),
                      t['amount'],
                    ),
                    '${t['remark'] ?? ''}',
                    SkCell.text(fmtDayCell(context, t['created_at']), t['created_at']),
                    SkCell.text(fmtTime(t['created_at']), '${t['created_at'] ?? ''}'.split(' ').last),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
