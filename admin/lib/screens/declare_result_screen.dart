import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_cards.dart';

class DeclareResultScreen extends StatefulWidget {
  final String title;
  final int? initialMarketId;
  final String? initialDate;
  final String? initialSession;

  const DeclareResultScreen({
    super.key,
    this.title = 'DECLARE RESULT',
    this.initialMarketId,
    this.initialDate,
    this.initialSession,
  });

  @override
  State<DeclareResultScreen> createState() => _DeclareResultScreenState();
}

class _DeclareResultScreenState extends State<DeclareResultScreen> {
  final _dateCtrl = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
  final _filterDateCtrl = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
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
      _dateCtrl.text = widget.initialDate!;
    }
    if (widget.initialSession != null && (widget.initialSession == 'open' || widget.initialSession == 'close')) {
      _selectedSession = widget.initialSession!;
    }
    _init();
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _filterDateCtrl.dispose();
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
      if (date.isNotEmpty) _dateCtrl.text = date;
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
      final res = await AdminApi.instance.get('/admin/results', query: {'date': _filterDateCtrl.text.trim()});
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
      final ok = await _confirmDialog(
        'Confirm Result Declaration',
        'Declare ${_selectedSession.toUpperCase()} result ${_pannaCtrl.text.trim()} (Digit ${_digitCtrl.text.trim()}) for $mName on ${_dateCtrl.text.trim()}?\n\nThis will immediately credit winning players.',
        confirmLabel: 'DECLARE',
        confirmColor: AppColors.success,
      );
      if (!ok) return;
    }
    setState(() => _loading = true);
    try {
      final data = await AdminApi.instance.post('/admin/results/declare', {
        'market_id': _selectedMarketId,
        'result_date': _dateCtrl.text.trim(),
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
    final ok = await _confirmDialog(
      'Confirm Revert',
      'Revert ${session.toUpperCase()} result on $date? All bids for this session will be refunded and any winning payouts reversed.',
      confirmLabel: 'Revert',
      confirmColor: AppColors.danger,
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

  Future<bool> _confirmDialog(
    String title,
    String body, {
    required String confirmLabel,
    required Color confirmColor,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        content: Text(body, style: const TextStyle(fontSize: 13.5)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: confirmColor, foregroundColor: Colors.white),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return res == true;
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
            Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const Text('Dashboards  /  Declare Result', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ],
        ),
        const SizedBox(height: 20),
        if (_overdueLoading || _overdue.isNotEmpty) ...[
          _buildOverdueCard(),
          const SizedBox(height: 20),
        ],
        Container(
          decoration: skoteCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Game', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  _fieldBox(
                    'Result Date',
                    SizedBox(
                      width: 180,
                      child: TextField(
                        controller: _dateCtrl,
                        style: const TextStyle(fontSize: 13),
                        decoration: _dec().copyWith(
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today_outlined, size: 16),
                            onPressed: () async {
                              final initial = DateTime.tryParse(_dateCtrl.text.trim()) ?? DateTime.now();
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: initial,
                                firstDate: DateTime(2024),
                                lastDate: DateTime.now().add(const Duration(days: 1)),
                              );
                              if (picked != null) {
                                setState(() => _dateCtrl.text = picked.toIso8601String().split('T').first);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  _fieldBox(
                    'Game Name',
                    SizedBox(
                      width: 260,
                      child: DropdownButtonFormField<int>(
                        initialValue: _selectedMarketId > 0 ? _selectedMarketId : null,
                        isExpanded: true,
                        decoration: _dec(),
                        items: _markets
                            .map((m) => DropdownMenuItem(
                                  value: int.tryParse('${m['id']}') ?? 0,
                                  child: Text('${m['name']} (${m['open_time']} - ${m['close_time']})',
                                      style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedMarketId = v ?? 0),
                      ),
                    ),
                  ),
                  _fieldBox(
                    'Session',
                    SizedBox(
                      width: 150,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedSession,
                        decoration: _dec(),
                        items: const [
                          DropdownMenuItem(value: 'open', child: Text('Open', style: TextStyle(fontSize: 13))),
                          DropdownMenuItem(value: 'close', child: Text('Close', style: TextStyle(fontSize: 13))),
                        ],
                        onChanged: (v) => setState(() => _selectedSession = v ?? 'open'),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 38,
                    child: ElevatedButton(
                      onPressed: () => setState(() => _showDeclareInputs = true),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                      child: const Text('Go', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
              if (_showDeclareInputs) ...[
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    _fieldBox(
                      'Panna (3 digits)',
                      SizedBox(
                        width: 160,
                        child: TextField(
                          controller: _pannaCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 3,
                          onChanged: _onPannaChanged,
                          style: const TextStyle(fontSize: 13),
                          decoration: _dec(hint: 'Enter Panna').copyWith(counterText: ''),
                        ),
                      ),
                    ),
                    _fieldBox(
                      'Digit',
                      SizedBox(
                        width: 120,
                        child: TextField(
                          controller: _digitCtrl,
                          readOnly: true,
                          style: const TextStyle(fontSize: 13),
                          decoration: _dec(hint: 'Auto'),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 38,
                      child: ElevatedButton(
                        onPressed: _loading ? null : () => _submitDeclare(preview: true),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                        child: const Text('Show Winner', style: TextStyle(fontSize: 13)),
                      ),
                    ),
                    SizedBox(
                      height: 38,
                      child: ElevatedButton(
                        onPressed: _loading ? null : () => _submitDeclare(preview: false),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white),
                        child: const Text('DECLARE', style: TextStyle(fontSize: 13)),
                      ),
                    ),
                  ],
                ),
                if (_previewWinners.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Matching Winners (${_previewWinners.length})',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  for (final w in _previewWinners)
                    ListTile(
                      dense: true,
                      title: Text('${w['user_name']} (${w['mobile']})'),
                      subtitle: Text('${w['mode_key']} • ${w['number_val']} • Bid ₹${w['points']}'),
                      trailing: Text('Win ₹${w['won_amount']}',
                          style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
                    ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: skoteCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                Row(
                  children: [
                    SizedBox(
                      width: 190,
                      child: TextField(
                        controller: _filterDateCtrl,
                        readOnly: true,
                        onTap: () async {
                          final initial = DateTime.tryParse(_filterDateCtrl.text.trim()) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now().add(const Duration(days: 1)),
                          );
                          if (picked != null) {
                            setState(() => _filterDateCtrl.text = picked.toIso8601String().split('T').first);
                            _loadHistory();
                          }
                        },
                        style: const TextStyle(fontSize: 13),
                        decoration: _dec().copyWith(
                          labelText: 'Result Date',
                          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 16),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _loadHistory,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                      child: const Text('Filter'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Today Result History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 920),
                    child: Table(
                      border: TableBorder.all(color: AppColors.borderLight, width: 1),
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
                          children: [
                            _th('#'),
                            _th('Game Name'),
                            _th('Result Date'),
                            _th('Open Declare Time'),
                            _th('Close Declare Time'),
                            _th('Open Number'),
                            _th('Close Number'),
                            _th('Action'),
                          ],
                        ),
                        if (_history.isEmpty)
                          TableRow(
                            children: [
                              _td(const Text('-', style: TextStyle(fontSize: 13))),
                              _td(const Text('No results declared for this date',
                                  style: TextStyle(fontSize: 13, color: AppColors.textMuted))),
                              _td(const Text('-')),
                              _td(const Text('-')),
                              _td(const Text('-')),
                              _td(const Text('-')),
                              _td(const Text('-')),
                              _td(const Text('-')),
                            ],
                          )
                        else
                          ..._history.asMap().entries.map((entry) {
                            final idx = entry.key + 1;
                            final row = entry.value;
                            final mid = int.tryParse('${row['market_id']}') ?? 0;
                            final d = '${row['result_date'] ?? ''}';
                            return TableRow(
                              children: [
                                _td(Text('$idx', style: const TextStyle(fontSize: 13))),
                                _td(Text('${row['market_name'] ?? ''}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
                                _td(Text(d, style: const TextStyle(fontSize: 13))),
                                _td(Text('${row['open_declared_at'] ?? '-'}', style: const TextStyle(fontSize: 12))),
                                _td(Text('${row['close_declared_at'] ?? '-'}', style: const TextStyle(fontSize: 12))),
                                _td(Text('${row['open_panna'] ?? '***'}-${row['open_digit'] ?? '*'}',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                                _td(Text('${row['close_digit'] ?? '*'}-${row['close_panna'] ?? '***'}',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                                _td(Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    if (row['open_panna'] != null)
                                      ElevatedButton.icon(
                                        onPressed: () => _revert(mid, d, 'open'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.danger,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          minimumSize: const Size(0, 28),
                                        ),
                                        icon: const Icon(Icons.delete_outline, size: 14),
                                        label: const Text('Delete Open', style: TextStyle(fontSize: 11)),
                                      ),
                                    if (row['close_panna'] != null)
                                      ElevatedButton.icon(
                                        onPressed: () => _revert(mid, d, 'close'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.danger,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          minimumSize: const Size(0, 28),
                                        ),
                                        icon: const Icon(Icons.delete_outline, size: 14),
                                        label: const Text('Delete Close', style: TextStyle(fontSize: 11)),
                                      ),
                                    if (row['open_panna'] == null && row['close_panna'] == null)
                                      const Text('-', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                                  ],
                                )),
                              ],
                            );
                          }),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOverdueCard() {
    return Container(
      decoration: skoteCardDecoration().copyWith(
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pending / Overdue Results (${_overdue.length})',
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Refresh overdue list',
                onPressed: _overdueLoading ? null : _loadOverdue,
                icon: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Games whose scheduled time has passed but result is not yet declared. Declare manually to settle pending bids.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          if (_overdueLoading && _overdue.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 720),
                child: Table(
                  border: TableBorder.all(color: AppColors.borderLight, width: 1),
                  children: [
                    TableRow(
                      decoration: const BoxDecoration(color: Color(0xFFFFF5F5)),
                      children: [
                        _th('Game Name'),
                        _th('Date'),
                        _th('Session'),
                        _th('Time'),
                        _th('Pending Bids'),
                        _th('Action'),
                      ],
                    ),
                    ..._overdue.map((item) {
                      final sess = '${item['session'] ?? 'open'}'.toUpperCase();
                      final isCloseBlocked = sess == 'CLOSE' && item['open_declared'] != true;
                      final bidsCount = int.tryParse('${item['pending_bids_count'] ?? 0}') ?? 0;
                      final pts = item['pending_points'] ?? 0;
                      return TableRow(
                        children: [
                          _td(Text('${item['market_name'] ?? ''}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                          _td(Text('${item['result_date'] ?? ''}', style: const TextStyle(fontSize: 12.5))),
                          _td(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: (sess == 'OPEN' ? AppColors.primary : const Color(0xFFF1B44C))
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              sess,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: sess == 'OPEN' ? AppColors.primary : const Color(0xFFD69324),
                              ),
                            ),
                          )),
                          _td(Text('${item['scheduled_time'] ?? ''}', style: const TextStyle(fontSize: 12.5))),
                          _td(Text(
                            bidsCount > 0 ? '$bidsCount bids (₹$pts)' : '0 bids',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: bidsCount > 0 ? FontWeight.w600 : FontWeight.w400,
                              color: bidsCount > 0 ? AppColors.danger : AppColors.textMuted,
                            ),
                          )),
                          _td(ElevatedButton(
                            onPressed: isCloseBlocked ? null : () => _selectOverdueItem(item),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              minimumSize: const Size(0, 30),
                            ),
                            child: Text(
                              isCloseBlocked ? 'Declare Open First' : 'Declare Now',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          )),
                        ],
                      );
                    }),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _fieldBox(String label, Widget child) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          child,
        ],
      );

  InputDecoration _dec({String? hint}) => InputDecoration(
        isDense: true,
        hintText: hint,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
      );

  Widget _th(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  Widget _td(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Align(alignment: Alignment.centerLeft, child: child),
      );
}
