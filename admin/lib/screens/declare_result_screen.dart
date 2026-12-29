import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

class DeclareResultScreen extends StatefulWidget {
  final int? initialMarketId;
  final String? initialDate;
  final String? initialSession;

  const DeclareResultScreen({
    super.key,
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
  List<Map<String, dynamic>> _previewWinners = [];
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
      final m = await AdminApi.instance.get('/admin/markets');
      if (m is List && mounted) {
        setState(() {
          _markets = m.cast<Map<String, dynamic>>();
          if (widget.initialMarketId != null && widget.initialMarketId! > 0) {
            _selectedMarketId = widget.initialMarketId!;
            _showDeclareInputs = true;
          } else if (_markets.isNotEmpty) {
            _selectedMarketId = int.tryParse('${_markets.first['id']}') ?? 0;
          }
        });
      }
      await Future.wait([_loadHistory(), _loadOverdue()]);
    } catch (_) {}
  }

  Future<void> _loadOverdue() async {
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
      _previewWinners = [];
      _pannaCtrl.clear();
      _digitCtrl.clear();
    });
    _toast('Ready to declare ${item['market_name']} ($sess) for $date');
  }

  Future<void> _loadHistory() async {
    try {
      final res = await AdminApi.instance.get('/admin/results', query: {'date': _historyDate});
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
    if (_selectedMarketId <= 0 || _pannaCtrl.text.trim().length != 3) {
      _toast('Select market and enter 3-digit Panna');
      return;
    }
    if (!preview) {
      final mName = _markets
          .firstWhere(
            (m) => (int.tryParse('${m['id']}') ?? 0) == _selectedMarketId,
            orElse: () => {'name': 'Selected Market'},
          )['name'];
      final ok = await skConfirm(
        context,
        title: 'Confirm Result Declaration',
        message: 'Declare ${_selectedSession.toUpperCase()} result ${_pannaCtrl.text.trim()} (Digit ${_digitCtrl.text.trim()}) for $mName on ${fmtDay(_date)}?\n\nThis will immediately credit winning players.',
        yes: 'DECLARE',
        color: AppColors.success,
      );
      if (!ok) return;
    }
    setState(() => _loading = true);
    try {
      final data = await AdminApi.instance.post('/admin/results/declare', {
        'market_id': _selectedMarketId,
        'result_date': _date,
        'session': _selectedSession,
        'panna': _pannaCtrl.text.trim(),
        'preview': preview,
      });
      if (preview && data is Map) {
        setState(() {
          _previewWinners = ((data['winners'] as List?) ?? []).cast<Map<String, dynamic>>();
        });
        _toast('Preview: ${_previewWinners.length} winner(s), ₹${data['total_winning_amount'] ?? 0}');
      } else {
        setState(() {
          _previewWinners = [];
          _pannaCtrl.clear();
          _digitCtrl.clear();
        });
        _toast('Result declared & winners credited');
        await Future.wait([_loadHistory(), _loadOverdue()]);
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _revert(int marketId, String date, String session) async {
    final ok = await skConfirm(
      context,
      title: 'Confirm Revert',
      message: 'Revert ${session.toUpperCase()} result on $date? All bids for this session will be refunded and any winning payouts reversed.',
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
      await Future.wait([_loadHistory(), _loadOverdue()]);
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
        if (_overdue.isNotEmpty) ...[_buildOverdueCard(), const SizedBox(height: kGap)],
        _buildSelectCard(),
        const SizedBox(height: kGap),
        _buildHistoryCard(),
      ],
    );
  }

  Widget _buildSelectCard() {
    return SkCard(
      title: 'Select Game',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkGrid(cols: [
            SkCol(3, SkField('Result Date', SkDate(value: _date, onChanged: (v) => setState(() => _date = v)))),
            SkCol(
              4,
              SkField(
                'Game Name',
                SkSelect<int>(
                  value: _selectedMarketId,
                  hint: 'Select Game Name',
                  items: [
                    for (final m in _markets)
                      (
                        int.tryParse('${m['id']}') ?? 0,
                        '${m['name']} (${_hhmm(m['open_time'])} - ${_hhmm(m['close_time'])})',
                      ),
                  ],
                  onChanged: (v) => setState(() => _selectedMarketId = v ?? 0),
                ),
              ),
            ),
            SkCol(
              3,
              SkField(
                'Session',
                SkSelect<String>(
                  value: _selectedSession,
                  items: const [('open', 'Open'), ('close', 'Close')],
                  onChanged: (v) => setState(() => _selectedSession = v ?? 'open'),
                ),
              ),
            ),
            SkCol(2, SkButton('Go', block: true, onPressed: () => setState(() => _showDeclareInputs = true))),
          ]),
          if (_showDeclareInputs) ...[
            const SizedBox(height: 20),
            const Divider(height: 1, color: AppColors.borderLight),
            const SizedBox(height: 20),
            SkGrid(cols: [
              SkCol(
                3,
                SkField(
                  'Panna',
                  SkInput(_pannaCtrl, hint: 'Enter 3 digits', number: true, maxLength: 3, onChanged: _onPannaChanged),
                ),
              ),
              SkCol(2, SkField('Digit', SkInput(_digitCtrl, hint: 'Auto', readOnly: true))),
              SkCol(
                3,
                SkButton('Show Winner', block: true, onPressed: _loading ? null : () => _submitDeclare(preview: true)),
              ),
              SkCol(
                2,
                SkButton(
                  'Declare',
                  block: true,
                  color: AppColors.success,
                  onPressed: _loading ? null : () => _submitDeclare(preview: false),
                ),
              ),
            ]),
            if (_previewWinners.isNotEmpty) ...[
              const SizedBox(height: 24),
              SkCardTitle('Winner List (${_previewWinners.length})'),
              const SizedBox(height: 12),
              SkTable(
                minWidth: 620,
                headers: const ['#', 'User Name', 'Mobile', 'Type', 'Number', 'Bid Points', 'Winning Amount'],
                rows: [
                  for (final (i, w) in _previewWinners.indexed)
                    [
                      '${i + 1}',
                      '${w['user_name']}',
                      '${w['mobile']}',
                      fmtMode(w['mode_key']),
                      '${w['number_val']}',
                      fmtNum(w['points']),
                      Text(
                        fmtNum(w['won_amount']),
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.success),
                      ),
                    ],
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryCard() {
    return SkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkGrid(cols: [
            SkCol(
              3,
              SkField('Result Date', SkDate(value: _historyDate, onChanged: (v) => setState(() => _historyDate = v))),
            ),
            SkCol(2, SkButton('Filter', block: true, onPressed: _loadHistory)),
          ]),
          const SizedBox(height: 24),
          const SkCardTitle('Today Result History'),
          const SizedBox(height: 16),
          SkTable(
            minWidth: 680,
            headers: const [
              '#',
              'Game Name',
              'Result Date',
              'Open Declare Time',
              'Close Declare Time',
              'Open Number',
              'Close Number',
              'Action',
            ],
            empty: 'No results declared for this date',
            rows: [for (final (i, r) in _history.indexed) _historyRow(i, r)],
          ),
        ],
      ),
    );
  }

  List<Object> _historyRow(int i, Map<String, dynamic> row) {
    final mid = int.tryParse('${row['market_id']}') ?? 0;
    final date = '${row['result_date'] ?? ''}';
    Widget delete(String session) => SkButton(
          'Delete ${session == 'open' ? 'Open' : 'Close'}',
          small: true,
          color: AppColors.danger,
          onPressed: () => _revert(mid, date, session),
        );
    return [
      '${i + 1}',
      '${row['market_name'] ?? ''}',
      fmtDay(date),
      fmtDateTime(row['open_declared_at']),
      fmtDateTime(row['close_declared_at']),
      row['open_panna'] == null ? '-' : '${row['open_digit'] ?? '*'}-${row['open_panna']}',
      row['close_panna'] == null ? '-' : '${row['close_digit'] ?? '*'}-${row['close_panna']}',
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          if (row['open_panna'] != null) delete('open'),
          if (row['close_panna'] != null) delete('close'),
        ],
      ),
    ];
  }

  Widget _buildOverdueCard() {
    return SkCard(
      title: 'Pending / Overdue Results (${_overdue.length})',
      trailing: SkButton(
        _overdueLoading ? 'Refreshing...' : 'Refresh',
        small: true,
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
        small: true,
        onPressed: blocked ? null : () => _selectOverdueItem(item),
      ),
    ];
  }

  static String _hhmm(Object? t) {
    final s = '${t ?? ''}';
    return RegExp(r'^\d\d:\d\d:\d\d$').hasMatch(s) ? s.substring(0, 5) : s;
  }
}
