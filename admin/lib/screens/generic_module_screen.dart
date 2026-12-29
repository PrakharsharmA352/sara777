import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

/// Dynamic module screen handling Wallet Requests, Bid Reports, Bid Revert,
/// Game Names, Game Rates, and Notifications against PHP API.
class GenericModuleScreen extends StatefulWidget {
  final String title;
  final void Function(int userId)? onOpenUser;
  final String? initialDate;
  final String? initialStatus;
  final String? initialMode;

  const GenericModuleScreen({
    super.key,
    required this.title,
    this.onOpenUser,
    this.initialDate,
    this.initialStatus,
    this.initialMode,
  });

  @override
  State<GenericModuleScreen> createState() => _GenericModuleScreenState();
}

class _GenericModuleScreenState extends State<GenericModuleScreen> {
  /// ISO date; empty shows every date (wallet lists only).
  String _date = isoToday();
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  /// Rate form fields per mode_key: (min bid, payout).
  final Map<String, (TextEditingController, TextEditingController)> _rateCtrls = {};
  bool _saving = false;

  // Shared filters for Bid / Winning / Wallet screens
  String _statusFilter = 'all';
  String _modeFilter = 'all';
  int _marketFilterId = 0;
  String _gameTypeFilter = 'all';
  String _sessionFilter = 'all';

  // For Send Notification
  final _notifTitleCtrl = TextEditingController();
  final _notifBodyCtrl = TextEditingController();

  // For Bid Revert & Market dropdowns
  List<Map<String, dynamic>> _markets = [];
  int _revertMarketId = 0;
  String _revertSession = 'open';

  @override
  void initState() {
    super.initState();
    final title = widget.title.toLowerCase();
    // Report pages open on today; request pages open on everything.
    if (title.contains('request')) _date = '';
    if (title == 'auto deposit history') _modeFilter = 'auto';
    if (title == 'add fund report') _modeFilter = 'manual';
    if (widget.initialDate?.isNotEmpty ?? false) _date = widget.initialDate!;
    if (widget.initialStatus?.isNotEmpty ?? false) _statusFilter = widget.initialStatus!;
    if (widget.initialMode?.isNotEmpty ?? false) _modeFilter = widget.initialMode!;
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    for (final c in _rateCtrls.values) {
      c.$1.dispose();
      c.$2.dispose();
    }
    super.dispose();
  }

  String get _kind {
    final l = widget.title.toLowerCase();
    if (l.contains('withdraw')) return 'withdraw';
    if (l.contains('fund') || l.contains('deposit')) return 'deposit';
    if (l.contains('bid revert')) return 'revert';
    if (l.contains('game name')) return 'markets';
    if (l.contains('rates')) return 'rates';
    if (l.contains('notice list')) return 'notice_list';
    if (l.contains('notification')) return 'notifications';
    return 'bids';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = AdminApi.instance;
      switch (_kind) {
        case 'deposit':
          final q = <String, String>{'type': 'deposit'};
          if (_statusFilter != 'all') q['status'] = _statusFilter;
          if (_modeFilter != 'all') q['mode'] = _modeFilter;
          if (_date.isNotEmpty) q['date'] = _date;
          final d = await api.get('/admin/wallet-requests', query: q);
          _rows = ((d as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'withdraw':
          final q = <String, String>{'type': 'withdraw'};
          if (_statusFilter != 'all') q['status'] = _statusFilter;
          if (_date.isNotEmpty) q['date'] = _date;
          final w = await api.get('/admin/wallet-requests', query: q);
          _rows = ((w as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'markets':
          final m = await api.get('/admin/markets');
          _rows = ((m as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'rates':
          final r = await api.get('/rates');
          _rows = ((r as List?) ?? []).cast<Map<String, dynamic>>();
          for (final rate in _rows) {
            final c = _rateCtrls.putIfAbsent(
                '${rate['mode_key']}', () => (TextEditingController(), TextEditingController()));
            c.$1.text = fmtNum(rate['min_bid']);
            c.$2.text = fmtNum(rate['payout_amount']);
          }
          break;
        case 'notifications':
        case 'notice_list':
          final n = await api.get('/notifications');
          _rows = ((n as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'revert':
          final m = await api.get('/admin/markets');
          _markets = ((m as List?) ?? []).cast<Map<String, dynamic>>();
          if (_markets.isNotEmpty && _revertMarketId == 0) {
            _revertMarketId = int.tryParse('${_markets.first['id']}') ?? 0;
          }
          break;
        default:
          if (_markets.isEmpty) {
            final m = await api.get('/admin/markets');
            if (m is List) _markets = m.cast<Map<String, dynamic>>();
          }
          final query = <String, String>{'date': _date};
          if (widget.title.toLowerCase().contains('winning')) {
            query['status'] = 'won';
          }
          if (_marketFilterId > 0) query['market_id'] = '$_marketFilterId';
          if (_gameTypeFilter != 'all') query['mode_key'] = _gameTypeFilter;
          if (_sessionFilter != 'all') query['session'] = _sessionFilter;
          final b = await api.get('/admin/reports/bids', query: query);
          _rows = ((b as List?) ?? []).cast<Map<String, dynamic>>();
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _processWallet(int id, String action) async {
    final approve = action == 'approve';
    final ok = await skConfirm(
      context,
      title: approve ? 'Approve Request' : 'Decline Request',
      message: approve
          ? 'Are you sure you want to approve request #$id?'
          : _kind == 'withdraw'
              ? 'Are you sure you want to decline request #$id? The amount will be refunded to the user automatically.'
              : 'Are you sure you want to decline request #$id?',
      yes: approve ? 'Approve' : 'Decline',
      color: approve ? AppColors.success : AppColors.danger,
    );
    if (!ok) return;
    try {
      await AdminApi.instance.post('/admin/wallet-requests/$id/process', {'action': action});
      _toast(approve ? 'Request approved' : 'Request declined');
      _load();
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _openMarketDialog([Map<String, dynamic>? existing]) async {
    final nameCtrl = TextEditingController(text: '${existing?['name'] ?? ''}');
    final openCtrl = TextEditingController(text: '${existing?['open_time'] ?? '10:00:00'}');
    final closeCtrl = TextEditingController(text: '${existing?['close_time'] ?? '11:00:00'}');
    final sortCtrl = TextEditingController(text: '${existing?['sort_order'] ?? 0}');
    bool active = existing == null || existing['is_active'] == 1 || existing['is_active'] == true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? 'Add Game' : 'Edit Game'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: SkGrid(cols: [
                SkCol(12, SkField('Game Name', SkInput(nameCtrl, hint: 'Enter game name'))),
                SkCol(6, SkField('Open Time (HH:MM:SS)', SkInput(openCtrl))),
                SkCol(6, SkField('Close Time (HH:MM:SS)', SkInput(closeCtrl))),
                SkCol(6, SkField('Sort Order', SkInput(sortCtrl, number: true))),
                SkCol(
                  6,
                  SkField(
                    'Status',
                    SkSelect<bool>(
                      value: active,
                      items: const [(true, 'Active'), (false, 'Inactive')],
                      onChanged: (v) => setDlg(() => active = v ?? true),
                    ),
                  ),
                ),
              ]),
            ),
          ),
          actions: [
            SkButton('Close', color: AppColors.textMuted, onPressed: () => Navigator.of(ctx).pop()),
            SkButton(
              'Submit',
              onPressed: () {
                Navigator.of(ctx).pop();
                _saveMarket(
                  id: existing?['id'],
                  name: nameCtrl.text.trim(),
                  open: openCtrl.text.trim(),
                  close: closeCtrl.text.trim(),
                  sort: int.tryParse(sortCtrl.text.trim()) ?? 0,
                  active: active,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveMarket({
    Object? id,
    required String name,
    required String open,
    required String close,
    required int sort,
    required bool active,
  }) async {
    try {
      await AdminApi.instance.post('/admin/markets', {
        if (id != null) 'id': id,
        'name': name,
        'open_time': open,
        'close_time': close,
        'sort_order': sort,
        'is_active': active,
      });
      _toast('Market saved');
      _load();
    } catch (e) {
      _toast('$e');
    }
  }

  Future<void> _toggleMarket(Map<String, dynamic> m, bool active) async {
    final ok = await skConfirm(
      context,
      title: active ? 'Activate Game' : 'Inactivate Game',
      message: 'Are you sure you want to make ${m['name']} ${active ? 'active' : 'inactive'}?',
      color: active ? AppColors.success : AppColors.danger,
    );
    if (!ok) return;
    await _saveMarket(
      id: m['id'],
      name: '${m['name']}',
      open: '${m['open_time']}',
      close: '${m['close_time']}',
      sort: int.tryParse('${m['sort_order'] ?? 0}') ?? 0,
      active: active,
    );
  }

  /// Saves only the rates that were edited.
  Future<void> _saveRates() async {
    final changes = <Map<String, dynamic>>[];
    for (final r in _rows) {
      final c = _rateCtrls['${r['mode_key']}']!;
      final min = double.tryParse(c.$1.text.trim());
      final payout = double.tryParse(c.$2.text.trim());
      if (min == null || min < 0 || payout == null || payout <= 0) {
        _toast('Enter valid values for ${r['title']}');
        return;
      }
      if (min != double.tryParse('${r['min_bid']}') || payout != double.tryParse('${r['payout_amount']}')) {
        changes.add({'mode_key': r['mode_key'], 'min_bid': min, 'payout_amount': payout});
      }
    }
    if (changes.isEmpty) {
      _toast('No changes to save');
      return;
    }
    setState(() => _saving = true);
    var saved = 0;
    try {
      for (final c in changes) {
        await AdminApi.instance.put('/admin/rates', c);
        saved++;
      }
      _toast('$saved rate(s) updated');
    } catch (e) {
      _toast('$saved of ${changes.length} rates updated. $e');
    }
    if (!mounted) return;
    setState(() => _saving = false);
    _load();
  }

  Future<void> _revertBids() async {
    final game = _markets.firstWhere((m) => '${m['id']}' == '$_revertMarketId', orElse: () => const {})['name'];
    if (game == null) {
      _toast('Please select a game');
      return;
    }
    final ok = await skConfirm(
      context,
      title: 'Confirm Bid Revert',
      message: 'Revert ${_revertSession.toUpperCase()} bids of $game on ${fmtDay(_date)} and refund users?',
      yes: 'Revert Bids',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      final res = await AdminApi.instance.post('/admin/results/revert', {
        'market_id': _revertMarketId,
        'result_date': _date,
        'session': _revertSession,
      });
      _toast('Reverted ${res['reverted_count'] ?? 0} bid(s)');
    } catch (e) {
      _toast('$e');
    }
  }

  /// True when the notice was sent.
  Future<bool> _sendNotification() async {
    try {
      await AdminApi.instance.post('/admin/notifications', {
        'title': _notifTitleCtrl.text.trim(),
        'body': _notifBodyCtrl.text.trim(),
      });
      _notifTitleCtrl.clear();
      _notifBodyCtrl.clear();
      _toast('Notification sent');
      _load();
      return true;
    } catch (e) {
      _toast('$e');
      return false;
    }
  }

  Future<void> _openNotificationDialog() => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Add Notification'),
          content: SizedBox(width: 420, child: _notificationFields()),
          actions: [
            SkButton('Close', color: AppColors.textMuted, onPressed: () => Navigator.of(ctx).pop()),
            SkButton('Submit', onPressed: () async {
              if (await _sendNotification() && ctx.mounted) Navigator.of(ctx).pop();
            }),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SkLoadingCard();
    return switch (_kind) {
      'revert' => _buildRevert(),
      'notice_list' => _buildNoticeList(),
      'notifications' => _buildSendNotification(),
      'markets' => _buildMarkets(),
      'rates' => _buildRates(),
      'deposit' || 'withdraw' => _buildWallet(),
      _ => _buildBids(),
    };
  }

  // -- Shared filter fields --------------------------------------------------

  Widget _dateField([String label = 'Date']) =>
      SkField(label, SkDate(value: _date, onChanged: (v) => setState(() => _date = v)));

  VoidCallback? _userTap(Map<String, dynamic> row) {
    final id = int.tryParse('${row['user_id'] ?? 0}') ?? 0;
    return id > 0 && widget.onOpenUser != null ? () => widget.onOpenUser!(id) : null;
  }

  // -- Bid / winning reports -------------------------------------------------

  static const _gameTypes = [
    ('all', 'All Game Types'),
    ('single_digits', 'Single Digit'),
    ('single_pana', 'Single Pana'),
    ('double_pana', 'Double Pana'),
    ('triple_paana', 'Triple Pana'),
    ('jodi', 'Jodi Digit'),
    ('half_sangam', 'Half Sangam'),
    ('full_sangam', 'Full Sangam'),
  ];

  Widget _buildBids() {
    final winning = widget.title.toLowerCase().contains('winning');
    final q = _searchCtrl.text.trim().toLowerCase();
    final rows = q.isEmpty
        ? _rows
        : _rows
            .where((b) => ['user_name', 'mobile', 'market_name', 'number_val']
                .any((k) => '${b[k] ?? ''}'.toLowerCase().contains(q)))
            .toList();
    final totalWon = _rows.fold<double>(0, (s, b) => s + (double.tryParse('${b['won_amount'] ?? 0}') ?? 0));

    return Column(
      children: [
        SkCard(
          title: winning ? 'Select Game' : 'Bid History Report',
          child: SkGrid(cols: [
            SkCol(3, _dateField(winning ? 'Result Date' : 'Date')),
            SkCol(
              3,
              SkField(
                'Game Name',
                SkSelect<int>(
                  value: _marketFilterId,
                  items: marketOptions(_markets, all: 'All Games'),
                  onChanged: (v) => setState(() => _marketFilterId = v ?? 0),
                ),
              ),
            ),
            SkCol(
              2,
              SkField(
                'Game Type',
                SkSelect<String>(
                  value: _gameTypeFilter,
                  items: _gameTypes,
                  onChanged: (v) => setState(() => _gameTypeFilter = v ?? 'all'),
                ),
              ),
            ),
            SkCol(
              2,
              SkField(
                'Session',
                SkSelect<String>(
                  value: _sessionFilter,
                  items: const [('all', 'All'), ('open', 'Open'), ('close', 'Close'), ('full', 'Full')],
                  onChanged: (v) => setState(() => _sessionFilter = v ?? 'all'),
                ),
              ),
            ),
            SkCol(2, SkButton(winning ? 'GET REPORT' : 'Submit', block: true, onPressed: _load)),
          ]),
        ),
        const SizedBox(height: kGap),
        SkCard(
          title: winning ? 'Winning History List' : 'Bid History List',
          trailing: SizedBox(
            width: 260,
            child: SkInput(_searchCtrl, hint: 'Search', onChanged: (_) => setState(() {})),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkTable(
                minWidth: 900,
                headers: [
                  '#',
                  winning ? 'User' : 'Name',
                  'Mobile',
                  'Bid Date',
                  'Bid Time',
                  'Game Name',
                  'Game Type',
                  'Session',
                  'Number',
                  winning ? 'Amount' : 'Points',
                  winning ? 'Won Amount' : 'Status',
                ],
                rows: [
                  for (final (i, b) in rows.indexed)
                    [
                      '${i + 1}',
                      SkLink('${b['user_name'] ?? ''}', onTap: _userTap(b)),
                      SkMobile('${b['mobile'] ?? ''}'),
                      fmtDay(b['bid_date']),
                      fmtTime(b['created_at']),
                      '${b['market_name'] ?? ''}',
                      fmtMode(b['mode_key']),
                      fmtMode(b['session']),
                      '${b['number_val'] ?? ''}',
                      fmtNum(b['points']),
                      if (winning) fmtNum(b['won_amount']) else SkBadge.bid(b['status']),
                    ],
                ],
              ),
              if (winning && _rows.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Total Winning : ${fmtNum(totalWon)} ₹',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ],
              // The API caps this report, so say so rather than let it read as the full day.
              if (_rows.length >= 300) ...[
                const SizedBox(height: 10),
                const Text('Showing the latest 300 bids. Use the filters above to narrow the list.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // -- Deposits / withdrawals ------------------------------------------------

  Widget _buildWallet() {
    final withdraw = _kind == 'withdraw';
    final report = widget.title.toLowerCase().contains('report');
    final listTitle = withdraw
        ? 'Withdraw Request List'
        : widget.title == 'Fund Request'
            ? 'Deposit Request List'
            : widget.title;
    final paid = _rows
        .where((r) => r['status'] == 'approved')
        .fold<double>(0, (s, r) => s + (double.tryParse('${r['amount'] ?? 0}') ?? 0));

    return Column(
      children: [
        SkCard(
          title: widget.title,
          child: SkGrid(cols: [
            SkCol(3, _dateField()),
            SkCol(
              3,
              SkField(
                'Status',
                SkSelect<String>(
                  value: _statusFilter,
                  items: const [
                    ('all', 'All'),
                    ('pending', 'Pending'),
                    ('approved', 'Success'),
                    ('rejected', 'Decline'),
                  ],
                  onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
                ),
              ),
            ),
            if (!withdraw)
              SkCol(
                2,
                SkField(
                  'Mode',
                  SkSelect<String>(
                    value: _modeFilter,
                    items: const [('all', 'All'), ('auto', 'UPI Auto'), ('manual', 'Manual')],
                    onChanged: (v) => setState(() => _modeFilter = v ?? 'all'),
                  ),
                ),
              ),
            SkCol(2, SkButton('Filter', block: true, onPressed: _load)),
            SkCol(
              2,
              SkButton('Clear', block: true, color: AppColors.danger, onPressed: () {
                _date = '';
                _statusFilter = 'all';
                _modeFilter = 'all';
                _load();
              }),
            ),
          ]),
        ),
        const SizedBox(height: kGap),
        SkCard(
          title: listTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (withdraw && report) ...[
                Container(
                  constraints: const BoxConstraints(minWidth: 210),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(4)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total Withdraw (${_date.isEmpty ? 'All dates' : fmtDay(_date)})',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text('₹ ${paid.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: Colors.white)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
              SkTable(
                minWidth: 680,
                headers: const ['#', 'User Name', 'Mobile', 'Amount', 'Date', 'Remark', 'Status', 'Action'],
                empty: withdraw ? 'No Withdraw Found' : 'No Deposit Found',
                rows: [
                  for (final (i, r) in _rows.indexed)
                    [
                      '${i + 1}',
                      SkLink('${r['user_name'] ?? ''}', onTap: _userTap(r)),
                      SkMobile('${r['mobile'] ?? ''}'),
                      fmtNum(r['amount']),
                      fmtDateTime(r['created_at']),
                      Text(
                        [fmtMode(r['method']), '${r['txn_ref'] ?? r['payout_detail'] ?? ''}']
                            .where((t) => t.isNotEmpty)
                            .join('\n'),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      SkBadge.request(r['status']),
                      _walletActions(r),
                    ],
                ],
              ),
              if (_rows.length >= 200) ...[
                const SizedBox(height: 10),
                const Text('Showing the latest 200 requests. Pick a date to narrow the list.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _walletActions(Map<String, dynamic> r) {
    final id = int.tryParse('${r['id']}') ?? 0;
    final pending = r['status'] == 'pending';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 76,
          child: SkButton('Accept',
              block: true,
              small: true,
              color: AppColors.success,
              onPressed: pending ? () => _processWallet(id, 'approve') : null),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: 76,
          child: SkButton('Decline',
              block: true,
              small: true,
              color: AppColors.danger,
              onPressed: pending ? () => _processWallet(id, 'reject') : null),
        ),
      ],
    );
  }

  // -- Bid revert ------------------------------------------------------------

  Widget _buildRevert() {
    return SkCard(
      title: 'Bid Revert Report',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkGrid(cols: [
            SkCol(3, _dateField()),
            SkCol(
              4,
              SkField(
                'Game Name',
                SkSelect<int>(
                  value: _revertMarketId,
                  items: marketOptions(_markets),
                  hint: '-Select Game Name-',
                  onChanged: (v) => setState(() => _revertMarketId = v ?? 0),
                ),
              ),
            ),
            SkCol(
              3,
              SkField(
                'Session',
                SkSelect<String>(
                  value: _revertSession,
                  items: const [('open', 'Open'), ('close', 'Close')],
                  onChanged: (v) => setState(() => _revertSession = v ?? 'open'),
                ),
              ),
            ),
            SkCol(2, SkButton('Revert Bids', block: true, color: AppColors.danger, onPressed: _revertBids)),
          ]),
          const SizedBox(height: 16),
          const Text(
            'Reverts the declared bids for this date, game and session, and refunds the points to users.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // -- Games -----------------------------------------------------------------

  Widget _buildMarkets() {
    String hhmm(Object? t) => '${t ?? ''}'.length >= 5 ? '$t'.substring(0, 5) : '${t ?? ''}';
    return SkCard(
      title: 'Game Name List',
      trailing: SkButton('Add Game', small: true, onPressed: () => _openMarketDialog()),
      child: SkTable(
        minWidth: 680,
        headers: const ['#', 'Game Name', 'Open Time', 'Close Time', 'Result', 'Status', 'Market Status', 'Action'],
        empty: 'No games found',
        rows: [
          for (final (i, m) in _rows.indexed) _marketRow(i, m, hhmm),
        ],
      ),
    );
  }

  List<Object> _marketRow(int i, Map<String, dynamic> m, String Function(Object?) hhmm) {
    final active = m['is_active'] == 1 || m['is_active'] == true;
    return [
      '${i + 1}',
      '${m['name']}',
      hhmm(m['open_time']),
      hhmm(m['close_time']),
      '${m['result_display'] ?? '*** - ** - ***'}',
      active ? const SkBadge('Active', AppColors.success) : const SkBadge('Inactive', AppColors.danger),
      '${m['status_label'] ?? (m['is_open_for_betting'] == true ? 'Market Running' : 'Market Close')}',
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          SkButton('Edit', small: true, outline: true, color: AppColors.info, onPressed: () => _openMarketDialog(m)),
          SkButton(
            active ? 'Inactive' : 'Active',
            small: true,
            outline: true,
            color: active ? AppColors.danger : AppColors.success,
            onPressed: () => _toggleMarket(m, !active),
          ),
        ],
      ),
    ];
  }

  Widget _buildRates() {
    return SkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_rows.isEmpty) const Text('No game rates found', style: TextStyle(fontSize: 13)),
          SkGrid(cols: [
            for (final r in _rows) ...[
              SkCol(6, SkField('${r['title']} Min Bid', SkInput(_rateCtrls['${r['mode_key']}']!.$1, number: true))),
              SkCol(
                6,
                SkField(
                  '${r['title']} Winning Rate (per ${fmtNum(r['base_amount'])})',
                  SkInput(_rateCtrls['${r['mode_key']}']!.$2, number: true),
                ),
              ),
            ],
          ]),
          const SizedBox(height: 20),
          SkButton(_saving ? 'Saving...' : 'Submit', onPressed: _saving || _rows.isEmpty ? null : _saveRates),
        ],
      ),
    );
  }

  // -- Notices ---------------------------------------------------------------

  Widget _notificationFields() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SkField('Notice Title', SkInput(_notifTitleCtrl, hint: 'Enter title')),
          const SizedBox(height: 16),
          SkField('Notice Message', SkInput(_notifBodyCtrl, hint: 'Enter message', maxLines: 4)),
        ],
      );

  Widget _buildSendNotification() => SkCard(
        title: 'Push Notification',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _notificationFields(),
            const SizedBox(height: 16),
            SkButton('Push notifications', onPressed: _sendNotification),
          ],
        ),
      );

  Widget _buildNoticeList() => SkCard(
        title: 'Notification List',
        trailing: SkButton('Add Notification', small: true, onPressed: _openNotificationDialog),
        child: SkTable(
          headers: const ['#', 'Title', 'Message', 'Date & Time'],
          minWidth: 620,
          empty: 'No notices found',
          rows: [
            for (final (i, n) in _rows.indexed)
              ['${i + 1}', '${n['title'] ?? ''}', '${n['body'] ?? ''}', fmtDateTime(n['created_at'])],
          ],
        ),
      );
}
