import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

class DeclareResultScreen extends StatefulWidget {
  /// 'main', 'starline' (Open only) or 'gali' (one Jodi) games.
  final String category;
  final int? initialMarketId;
  final String? initialDate;
  final String? initialSession;

  const DeclareResultScreen({
    super.key,
    this.category = 'main',
    this.initialMarketId,
    this.initialDate,
    this.initialSession,
  });

  @override
  State<DeclareResultScreen> createState() => _DeclareResultScreenState();
}

class _DeclareResultScreenState extends State<DeclareResultScreen> {
  String _date = isoToday();
  String _historyDate = isoToday();
  final _pannaCtrl = TextEditingController();
  final _digitCtrl = TextEditingController();

  List<Map<String, dynamic>> _markets = [];
  List<Map<String, dynamic>> _history = [];
  List<Map<String, dynamic>> _overdue = [];

  /// Games whose result for [_date] is complete; they are left out of the list.
  Set<int> _done = {};
  int _selectedMarketId = 0;
  String _selectedSession = 'open';
  bool _showDeclareInputs = false;
  bool _loading = false;
  bool _overdueLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialDate != null && widget.initialDate!.isNotEmpty) {
      _date = widget.initialDate!;
    }
    if (widget.initialSession != null && (widget.initialSession == 'open' || widget.initialSession == 'close')) {
      _selectedSession = widget.initialSession!;
    }
    _init();
  }

  @override
  void dispose() {
    _pannaCtrl.dispose();
    _digitCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final m = await AdminApi.instance.get('/admin/markets', query: {'category': widget.category});
      if (m is List && mounted) {
        setState(() {
          _markets = m.cast<Map<String, dynamic>>();
          if (widget.initialMarketId != null && widget.initialMarketId! > 0) {
            _selectedMarketId = widget.initialMarketId!;
            _showDeclareInputs = true;
          }
        });
      }
      await Future.wait([_loadHistory(), _loadDone(), _loadOverdue()]);
    } catch (_) {}
  }

  bool get _gali => widget.category == 'gali';

  Future<void> _loadDone() async {
    try {
      final date = _date;
      final res = await AdminApi.instance.get('/admin/results', query: {'date': date, 'category': widget.category});
      if (res is! List || !mounted || date != _date) return;
      final last = switch (widget.category) { 'starline' => 'open_panna', 'gali' => 'close_digit', _ => 'close_panna' };
      setState(() => _done = {
            for (final r in res)
              if (r[last] != null) int.tryParse('${r['market_id']}') ?? 0,
          });
    } catch (_) {}
  }

  void _setDate(String date) {
    setState(() => _date = date);
    _loadDone();
  }

  Future<void> _loadOverdue() async {
    if (widget.category != 'main') return;
    if (mounted) setState(() => _overdueLoading = true);
    try {
      final res = await AdminApi.instance.get('/admin/results/pending-overdue');
      if (res is List && mounted) {
        setState(() => _overdue = res.cast<Map<String, dynamic>>());
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _overdueLoading = false);
    }
  }

  void _selectOverdueItem(Map<String, dynamic> item) {
    final mid = int.tryParse('${item['market_id']}') ?? 0;
    final date = '${item['result_date'] ?? ''}';
    final sess = '${item['session'] ?? 'open'}'.toLowerCase();
    setState(() {
      _selectedMarketId = mid;
      if (date.isNotEmpty) _date = date;
      _selectedSession = sess == 'close' ? 'close' : 'open';
      _showDeclareInputs = true;
      _pannaCtrl.clear();
      _digitCtrl.clear();
    });
    _toast('Ready to declare ${item['market_name']} ($sess) for $date');
  }

  Future<void> _loadHistory() async {
    try {
      final res =
          await AdminApi.instance.get('/admin/results', query: {'date': _historyDate, 'category': widget.category});
      if (res is List && mounted) {
        setState(() => _history = res.cast<Map<String, dynamic>>());
      }
    } catch (_) {}
  }

  void _onPannaChanged(String val) {
    if (val.length == 3 && int.tryParse(val) != null) {
      final sum = val.split('').fold<int>(0, (s, c) => s + int.parse(c));
      _digitCtrl.text = '${sum % 10}';
    } else {
      _digitCtrl.clear();
    }
  }

  Future<void> _submitDeclare({required bool preview}) async {
    final number = _pannaCtrl.text.trim();
    if (_selectedMarketId <= 0) return _toast('Please select a game');
    if (number.length != (_gali ? 2 : 3)) return _toast(_gali ? 'Enter a 2-digit Jodi' : 'Enter a 3-digit Panna');
    if (!preview) {
      final name = _markets.firstWhere((m) => '${m['id']}' == '$_selectedMarketId', orElse: () => const {})['name'];
      final ok = await skConfirm(
        context,
        title: 'Confirm Result Declaration',
        message: _gali
            ? 'Declare Jodi $number for $name on ${fmtDay(_date)}?\n\nThis will immediately credit winning players.'
            : 'Declare ${_selectedSession.toUpperCase()} result $number (Digit ${_digitCtrl.text.trim()}) for $name on ${fmtDay(_date)}?\n\nThis will immediately credit winning players.',
        yes: 'DECLARE',
        color: AppColors.success,
      );
      if (!ok) return;
    }
    setState(() => _loading = true);
    try {
      final body = {'market_id': _selectedMarketId, 'result_date': _date};
      final data = await AdminApi.instance.post(
        _gali ? '/admin/results/jodi' : '/admin/results/declare',
        {
          ...body,
          'preview': preview,
          if (_gali) 'jodi': number else ...{'session': _selectedSession, 'panna': number},
        },
      );
      if (preview) return await _showWinners(Map<String, dynamic>.from(data as Map));
      setState(() {
        _pannaCtrl.clear();
        _digitCtrl.clear();
      });
      _toast('Result declared & winners credited');
      await Future.wait([_loadHistory(), _loadDone(), _loadOverdue()]);
      if (mounted && _done.contains(_selectedMarketId)) {
        setState(() {
          _selectedMarketId = 0;
          _showDeclareInputs = false;
        });
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showWinners(Map<String, dynamic> data) {
    final winners = ((data['winners'] as List?) ?? []).cast<Map<String, dynamic>>();
    Widget total(String label, Object? value) => Text.rich(
          TextSpan(text: '$label : ', children: [
            TextSpan(text: fmtNum(value ?? 0), style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          style: const TextStyle(fontSize: 16.25, height: 1.5, fontWeight: FontWeight.w500),
        );
    return showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Expanded(child: SkCardTitle('Winner List')),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ]),
                const Divider(height: 24),
                total('Total Bid Amount', data['total_bid_amount']),
                total('Total Winning Amount', data['total_winning_amount']),
                const SizedBox(height: 12),
                SkTable(
                  minWidth: 560,
                  headers: const ['#', 'User Name', 'Bid Points', 'Winning Amount', 'Type', 'Bid TX ID'],
                  empty: 'No winners',
                  rows: [
                    for (final (i, w) in winners.indexed)
                      [
                        '${i + 1}',
                        '${w['user_name']}',
                        fmtNum(w['points']),
                        fmtNum(w['won_amount']),
                        '${fmtMode(w['mode_key'])} ( ${w['number_val']} )',
                        '${w['bid_id'] ?? ''}',
                      ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _revert(int marketId, String date, String session) async {
    final ok = await skConfirm(
      context,
      title: 'Confirm Revert',
      message:
          'Revert ${session.toUpperCase()} result on $date? All bids for this session will be refunded and any winning payouts reversed.',
      yes: 'Revert',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await AdminApi.instance.post('/admin/results/revert', {
        'market_id': marketId,
        'result_date': date,
        'session': session,
      });
      _toast('Session $session reverted');
      await Future.wait([_loadHistory(), _loadDone(), _loadOverdue()]);
    } catch (e) {
      _toast('$e');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildSelectCard(),
        const SizedBox(height: kGap),
        // if (_overdue.isNotEmpty) ...[_buildOverdueCard(), const SizedBox(height: kGap)],
        _buildHistoryCard(),
      ],
    );
  }

  Widget _buildSelectCard() {
    final session = _selectedSession == 'close' ? 'Close' : 'Open';
    return SkCard.filter(
      title: 'Select Game',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkGrid(cols: [
            SkCol(3, SkField('Result Date', SkDate(value: _date, onChanged: _setDate))),
            SkCol(
              3,
              SkField(
                'Game Name',
                SkSelect<int>(
                  value: _selectedMarketId,
                  hint: 'Select Game Name',
                  items: marketOptions(
                    // The chosen game stays, so its Open or Close can still be seen.
                    _markets
                        .where(
                            (m) => !_done.contains(int.tryParse('${m['id']}')) || '${m['id']}' == '$_selectedMarketId')
                        .toList(),
                    times: true,
                  ),
                  onChanged: (v) => setState(() => _selectedMarketId = v ?? 0),
                ),
              ),
            ),
            if (!_gali)
              SkCol(
                3,
                SkField(
                  'Session',
                  SkSelect<String>(
                    value: _selectedSession,
                    items: [('open', 'Open'), if (widget.category == 'main') ('close', 'Close')],
                    onChanged: (v) => setState(() {
                      _selectedSession = v ?? 'open';
                      _pannaCtrl.clear();
                      _digitCtrl.clear();
                    }),
                  ),
                ),
              ),
            SkCol(
              2,
              SkButton('Go', block: true, onPressed: () {
                if (_selectedMarketId <= 0) return _toast('Please select a game');
                setState(() => _showDeclareInputs = true);
              }),
            ),
          ]),
          if (_showDeclareInputs) ...[
            const SizedBox(height: 24),
            SkGrid(cols: [
              SkCol(
                3,
                _gali
                    ? SkField('Jodi', SkInput(_pannaCtrl, number: true, maxLength: 2))
                    : SkField(
                        '$session Panna', SkInput(_pannaCtrl, number: true, maxLength: 3, onChanged: _onPannaChanged)),
              ),
              if (!_gali) SkCol(3, SkField('$session Digit', SkInput(_digitCtrl, readOnly: true))),
              SkCol(
                4,
                Row(children: [
                  SkButton('Show Winner',
                      color: AppColors.warning, onPressed: _loading ? null : () => _submitDeclare(preview: true)),
                  const SizedBox(width: 20),
                  SkButton('DECLARE',
                      color: AppColors.success, onPressed: _loading ? null : () => _submitDeclare(preview: false)),
                ]),
              ),
            ]),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryCard() {
    final starline = widget.category == 'starline';
    return Container(
      width: double.infinity,
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.fromLTRB(20, 35, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.translate(
            offset: const Offset(-12, 0),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 182,
              runSpacing: 24,
              children: [
                SizedBox(
                  width: 152,
                  child: SkField(
                    'Result Date',
                    SkDate(value: _historyDate, onChanged: (v) => setState(() => _historyDate = v)),
                  ),
                ),
                Transform.translate(
                  offset: Offset(isPhone(context) ? 12 : 0, 0),
                  child: SkButton('Filter', onPressed: _loadHistory),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SkCardTitle('Today Result History'),
          const SizedBox(height: 24),
          SkTable(
            minWidth: 860,
            headers: [
              '#',
              'Game Name',
              'Result Date',
              'Open Declare Time',
              if (!starline) 'Close Declare Time',
              'Open Number',
              if (!starline) 'Close Number',
              'Action',
            ],
            rows: [for (final (i, r) in _history.indexed) _historyRow(i, r, starline)],
          ),
        ],
      ),
    );
  }

  /// "5-249"; Galidesawar results have a digit alone.
  static String _number(Object? digit, Object? panna) =>
      digit == null && panna == null ? '-' : [digit ?? '*', if (panna != null) panna].join('-');

  List<Object> _historyRow(int i, Map<String, dynamic> row, bool starline) => [
        '${i + 1}',
        '${row['market_name'] ?? ''}',
        '${row['result_date'] ?? ''}',
        fmtDateTime(row['open_declared_at'], separator: ' '),
        if (!starline) fmtDateTime(row['close_declared_at'], separator: ' '),
        _number(row['open_digit'], row['open_panna']),
        if (!starline) _number(row['close_digit'], row['close_panna']),
        row['open_digit'] == null && row['close_digit'] == null
            ? ''
            : SkButton('Delete', color: AppColors.danger, onPressed: () => _deleteResult(row)),
      ];

  /// One Delete button per game; asks which session when both are declared.
  Future<void> _deleteResult(Map<String, dynamic> row) async {
    final mid = int.tryParse('${row['market_id']}') ?? 0;
    final date = '${row['result_date'] ?? ''}';
    if (_gali) return _deleteJodi(row, mid, date);
    final open = row['open_panna'] != null, close = row['close_panna'] != null;
    if (open != close) return _revert(mid, date, open ? 'open' : 'close');

    final session = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Result'),
        content: Text('Which result of ${row['market_name']} do you want to delete?'),
        actions: [
          SkButton('Cancel', color: AppColors.textMuted, onPressed: () => Navigator.of(ctx).pop()),
          SkButton('Open', color: AppColors.danger, onPressed: () => Navigator.of(ctx).pop('open')),
          SkButton('Close', color: AppColors.danger, onPressed: () => Navigator.of(ctx).pop('close')),
        ],
      ),
    );
    if (session != null) await _revert(mid, date, session);
  }

  Future<void> _deleteJodi(Map<String, dynamic> row, int marketId, String date) async {
    final ok = await skConfirm(
      context,
      title: 'Delete Result',
      message: 'Delete the result of ${row['market_name']} on ${fmtDay(date)}? '
          'All its bids will be refunded and any winning payouts taken back.',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await AdminApi.instance.delete('/admin/results/jodi/$marketId/$date');
      _toast('Result deleted and bids refunded');
      await Future.wait([_loadHistory(), _loadDone()]);
    } catch (e) {
      _toast('$e');
    }
  }

  Widget _buildOverdueCard() {
    return SkCard(
      title: 'Pending / Overdue Results (${_overdue.length})',
      titleGap: 7.5,
      bottom: 36,
      trailing: SkButton(
        _overdueLoading ? 'Refreshing...' : 'Refresh',
        size: SkSize.small,
        outline: true,
        onPressed: _overdueLoading ? null : _loadOverdue,
      ),
      child: SkTable(
        minWidth: 680,
        headers: const ['Game Name', 'Date', 'Session', 'Time', 'Pending Bids', 'Action'],
        rows: [for (final item in _overdue) _overdueRow(item)],
      ),
    );
  }

  List<Object> _overdueRow(Map<String, dynamic> item) {
    final close = '${item['session'] ?? 'open'}'.toLowerCase() == 'close';
    final blocked = close && item['open_declared'] != true;
    final bids = int.tryParse('${item['pending_bids_count'] ?? 0}') ?? 0;
    return [
      '${item['market_name'] ?? ''}',
      fmtDay(item['result_date']),
      SkBadge(close ? 'Close' : 'Open', close ? AppColors.warning : AppColors.primary),
      _hhmm(item['scheduled_time']),
      Text(
        bids > 0 ? '$bids bids (₹${fmtNum(item['pending_points'])})' : '0 bids',
        style: TextStyle(
          fontSize: 13,
          fontWeight: bids > 0 ? FontWeight.w600 : FontWeight.w400,
          color: bids > 0 ? AppColors.danger : AppColors.textMuted,
        ),
      ),
      SkButton(
        blocked ? 'Declare Open First' : 'Declare Now',
        size: SkSize.small,
        onPressed: blocked ? null : () => _selectOverdueItem(item),
      ),
    ];
  }

  static String _hhmm(Object? t) {
    final s = '${t ?? ''}';
    return RegExp(r'^\d\d:\d\d:\d\d$').hasMatch(s) ? s.substring(0, 5) : s;
  }
}
