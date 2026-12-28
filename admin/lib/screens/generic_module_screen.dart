import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/dashboard_cards.dart';
import '../widgets/whatsapp_icon.dart';

/// Dynamic module screen handling Wallet Requests, Bid Reports, Bid Revert,
/// Game Names, Game Rates, Settings, and Notifications against PHP API.
class GenericModuleScreen extends StatefulWidget {
  final String title;
  final String category;
  final void Function(int userId)? onOpenUser;
  final String? initialDate;
  final String? initialStatus;
  final String? initialMode;

  const GenericModuleScreen({
    super.key,
    required this.title,
    required this.category,
    this.onOpenUser,
    this.initialDate,
    this.initialStatus,
    this.initialMode,
  });

  @override
  State<GenericModuleScreen> createState() => _GenericModuleScreenState();
}

class _GenericModuleScreenState extends State<GenericModuleScreen> {
  final _dateCtrl = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic> _settings = {};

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
    if (widget.initialDate != null && widget.initialDate!.isNotEmpty) {
      _dateCtrl.text = widget.initialDate!;
    }
    if (widget.initialStatus != null && widget.initialStatus!.isNotEmpty) {
      _statusFilter = widget.initialStatus!;
    }
    if (widget.initialMode != null && widget.initialMode!.isNotEmpty) {
      _modeFilter = widget.initialMode!;
    }
    _load();
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    super.dispose();
  }

  bool _useDateFilter = false;

  String get _kind {
    final l = widget.title.toLowerCase();
    if (l.contains('withdraw')) return 'withdraw';
    if (l.contains('fund') || l.contains('deposit')) return 'deposit';
    if (l.contains('bid revert')) return 'revert';
    if (l.contains('game name')) return 'markets';
    if (l.contains('rates')) return 'rates';
    if (l.contains('settings') || l.contains('how to play')) return 'settings';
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
          if (_useDateFilter || (widget.initialDate != null && widget.initialDate!.isNotEmpty)) {
            q['date'] = _dateCtrl.text.trim();
          }
          final d = await api.get('/admin/wallet-requests', query: q);
          _rows = ((d as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'withdraw':
          final q = <String, String>{'type': 'withdraw'};
          if (_statusFilter != 'all') q['status'] = _statusFilter;
          if (_useDateFilter || (widget.initialDate != null && widget.initialDate!.isNotEmpty)) {
            q['date'] = _dateCtrl.text.trim();
          }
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
          break;
        case 'settings':
          final s = await api.get('/settings');
          if (s is Map<String, dynamic>) _settings = s;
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
          final query = <String, String>{'date': _dateCtrl.text.trim()};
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(action == 'approve' ? 'Confirm Approve' : 'Confirm Reject'),
        content: Text(
          action == 'approve'
              ? 'Approve wallet request #$id?'
              : 'Reject wallet request #$id? (Withdraw requests will refund the user automatically.)',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: action == 'approve' ? AppColors.success : AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: Text(action == 'approve' ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AdminApi.instance.post('/admin/wallet-requests/$id/process', {'action': action});
      _toast('Request ${action}ed');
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
          title: Text(existing == null ? 'Add Market' : 'Edit Market'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Market Name')),
              TextField(controller: openCtrl, decoration: const InputDecoration(labelText: 'Open Time (HH:MM:SS)')),
              TextField(controller: closeCtrl, decoration: const InputDecoration(labelText: 'Close Time (HH:MM:SS)')),
              TextField(controller: sortCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sort Order')),
              SwitchListTile(
                title: const Text('Active'),
                value: active,
                onChanged: (v) => setDlg(() => active = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(ctx).pop();
                try {
                  await AdminApi.instance.post('/admin/markets', {
                    if (existing != null) 'id': existing['id'],
                    'name': nameCtrl.text.trim(),
                    'open_time': openCtrl.text.trim(),
                    'close_time': closeCtrl.text.trim(),
                    'sort_order': int.tryParse(sortCtrl.text.trim()) ?? 0,
                    'is_active': active,
                  });
                  _toast('Market saved');
                  _load();
                } catch (e) {
                  _toast('$e');
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openRateDialog(Map<String, dynamic> rate) async {
    final minCtrl = TextEditingController(text: '${rate['min_bid'] ?? 10}');
    final payCtrl = TextEditingController(text: '${rate['payout_amount'] ?? 0}');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update ${rate['title']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: minCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min Bid')),
            TextField(controller: payCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Payout (per 10)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                await AdminApi.instance.put('/admin/rates', {
                  'mode_key': rate['mode_key'],
                  'min_bid': double.tryParse(minCtrl.text.trim()) ?? 10,
                  'payout_amount': double.tryParse(payCtrl.text.trim()) ?? 0,
                });
                _toast('Rate updated');
                _load();
              } catch (e) {
                _toast('$e');
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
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
            Text(widget.title.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded, size: 20)),
                Text('${widget.category}  /  ${widget.title}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (_loading)
          Container(
            decoration: skoteCardDecoration(),
            padding: const EdgeInsets.all(40),
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (_kind == 'revert')
          _buildRevertCard()
        else if (_kind == 'settings')
          _buildSettingsCard()
        else if (_kind == 'notifications' || _kind == 'notice_list')
          _buildNotificationsView()
        else
          _buildTableCard(),
      ],
    );
  }

  Widget _buildRevertCard() {
    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Bid Revert', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text(
            'Select a date, game, and session to revert declared bids and refund user points.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 185,
                child: TextField(
                  controller: _dateCtrl,
                  readOnly: true,
                  onTap: () async {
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
                  decoration: InputDecoration(
                    labelText: 'Result Date',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                    suffixIcon: const Icon(Icons.calendar_today_outlined, size: 16),
                  ),
                ),
              ),
              SizedBox(
                width: 240,
                child: DropdownButtonFormField<int>(
                  initialValue: _revertMarketId > 0 ? _revertMarketId : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Game Name',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  items: _markets
                      .map((m) => DropdownMenuItem(value: int.tryParse('${m['id']}'), child: Text('${m['name']}')))
                      .toList(),
                  onChanged: (v) => setState(() => _revertMarketId = v ?? 0),
                ),
              ),
              SizedBox(
                width: 140,
                child: DropdownButtonFormField<String>(
                  initialValue: _revertSession,
                  decoration: InputDecoration(
                    labelText: 'Session',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'open', child: Text('Open')),
                    DropdownMenuItem(value: 'close', child: Text('Close')),
                  ],
                  onChanged: (v) => setState(() => _revertSession = v ?? 'open'),
                ),
              ),
              SizedBox(
                height: 38,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Confirm Bid Revert'),
                        content: Text(
                          'Revert ${_revertSession.toUpperCase()} bids on ${_dateCtrl.text.trim()} and refund users?',
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                          ElevatedButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                            child: const Text('Revert Bids'),
                          ),
                        ],
                      ),
                    );
                    if (ok != true) return;
                    try {
                      final res = await AdminApi.instance.post('/admin/results/revert', {
                        'market_id': _revertMarketId,
                        'result_date': _dateCtrl.text.trim(),
                        'session': _revertSession,
                      });
                      _toast('Reverted ${res['reverted_count'] ?? 0} bid(s)');
                    } catch (e) {
                      _toast('$e');
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                  icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                  label: const Text('Revert Bids'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard() {
    final lower = widget.title.toLowerCase();
    final key = lower.contains('contact')
        ? 'contact'
        : lower.contains('how to play')
            ? 'how_to_play'
            : 'main';
    final map = Map<String, dynamic>.from((_settings[key] as Map?) ?? {});
    final ctrls = {for (final e in map.entries) e.key: TextEditingController(text: '${e.value}')};

    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${widget.title} ($key)', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          for (final entry in ctrls.entries) ...[
            Text(entry.key, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            TextField(
              controller: entry.value,
              decoration: InputDecoration(isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(4))),
            ),
            const SizedBox(height: 12),
          ],
          ElevatedButton(
            onPressed: () async {
              final updated = <String, dynamic>{};
              for (final e in ctrls.entries) {
                final orig = map[e.key];
                if (orig is int) {
                  updated[e.key] = int.tryParse(e.value.text.trim()) ?? orig;
                } else if (orig is List) {
                  updated[e.key] = orig;
                } else {
                  updated[e.key] = e.value.text.trim();
                }
              }
              try {
                await AdminApi.instance.put('/admin/settings', {'setting_key': key, 'value': updated});
                _toast('Settings saved');
                _load();
              } catch (e) {
                _toast('$e');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationsView() {
    final isListOnly = _kind == 'notice_list';
    return Column(
      children: [
        if (!isListOnly) ...[
          Container(
            decoration: skoteCardDecoration(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Send Broadcast Notification', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(
                  controller: _notifTitleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Notice Title',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notifBodyCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Notice Message',
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await AdminApi.instance.post('/admin/notifications', {
                        'title': _notifTitleCtrl.text.trim(),
                        'body': _notifBodyCtrl.text.trim(),
                      });
                      _notifTitleCtrl.clear();
                      _notifBodyCtrl.clear();
                      _toast('Notification sent');
                      _load();
                    } catch (e) {
                      _toast('$e');
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  child: const Text('Submit'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          decoration: skoteCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Notice List (${_rows.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 700),
                  child: Table(
                    border: TableBorder.all(color: AppColors.borderLight, width: 1),
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
                        children: [_th('#'), _th('Title'), _th('Message'), _th('Date')],
                      ),
                      if (_rows.isEmpty)
                        TableRow(children: [_td('-'), _td('No notices found'), _td('-'), _td('-')])
                      else
                        ..._rows.map((n) => TableRow(children: [
                              _td('${n['id'] ?? '-'}'),
                              _td('${n['title'] ?? ''}'),
                              _td('${n['body'] ?? ''}'),
                              _td('${n['created_at'] ?? ''}'),
                            ])),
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

  Widget _buildTableCard() {
    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_kind == 'bids')
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    SizedBox(
                      width: 165,
                      child: TextField(
                        controller: _dateCtrl,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Date',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today_outlined, size: 15),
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
                    SizedBox(
                      width: 185,
                      child: DropdownButtonFormField<int>(
                        initialValue: _marketFilterId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Game Name',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        items: [
                          const DropdownMenuItem(value: 0, child: Text('ALL Games', style: TextStyle(fontSize: 12.5))),
                          ..._markets.map((m) => DropdownMenuItem(
                                value: int.tryParse('${m['id']}') ?? 0,
                                child: Text('${m['name']}', style: const TextStyle(fontSize: 12.5)),
                              )),
                        ],
                        onChanged: (v) => setState(() => _marketFilterId = v ?? 0),
                      ),
                    ),
                    SizedBox(
                      width: 165,
                      child: DropdownButtonFormField<String>(
                        initialValue: _gameTypeFilter,
                        isExpanded: true,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Game Type',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All Types', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'single_digits', child: Text('Single Digit', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'single_pana', child: Text('Single Pana', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'double_pana', child: Text('Double Pana', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'triple_pana', child: Text('Triple Pana', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'jodi', child: Text('Jodi Digit', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'half_sangam', child: Text('Half Sangam', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'full_sangam', child: Text('Full Sangam', style: TextStyle(fontSize: 12.5))),
                        ],
                        onChanged: (v) => setState(() => _gameTypeFilter = v ?? 'all'),
                      ),
                    ),
                    SizedBox(
                      width: 120,
                      child: DropdownButtonFormField<String>(
                        initialValue: _sessionFilter,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: 'Session',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'open', child: Text('Open', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'close', child: Text('Close', style: TextStyle(fontSize: 12.5))),
                          DropdownMenuItem(value: 'full', child: Text('Full', style: TextStyle(fontSize: 12.5))),
                        ],
                        onChanged: (v) => setState(() => _sessionFilter = v ?? 'all'),
                      ),
                    ),
                    SizedBox(
                      height: 38,
                      child: ElevatedButton(
                        onPressed: _load,
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                        child: const Text('Submit'),
                      ),
                    ),
                  ],
                )
              else if (_kind == 'deposit' || _kind == 'withdraw')
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${widget.title} (${_rows.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    SizedBox(
                      width: 158,
                      child: TextField(
                        controller: _dateCtrl,
                        readOnly: true,
                        onTap: () async {
                          final initial = DateTime.tryParse(_dateCtrl.text.trim()) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now().add(const Duration(days: 1)),
                          );
                          if (picked != null) {
                            setState(() {
                              _dateCtrl.text = picked.toIso8601String().split('T').first;
                              _useDateFilter = true;
                            });
                            _load();
                          }
                        },
                        style: const TextStyle(fontSize: 12.5),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: _useDateFilter ? 'Date Filter' : 'All Dates',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 15),
                        ),
                      ),
                    ),
                    if (_useDateFilter)
                      TextButton(
                        onPressed: () {
                          setState(() => _useDateFilter = false);
                          _load();
                        },
                        child: const Text('Clear Date', style: TextStyle(fontSize: 12)),
                      ),
                    for (final s in ['all', 'pending', 'approved', 'rejected'])
                      ChoiceChip(
                        label: Text(
                          s.toUpperCase(),
                          style: TextStyle(fontSize: 11, color: _statusFilter == s ? Colors.white : AppColors.textDark),
                        ),
                        selected: _statusFilter == s,
                        selectedColor: AppColors.primary,
                        onSelected: (_) {
                          setState(() => _statusFilter = s);
                          _load();
                        },
                      ),
                    if (_kind == 'deposit') ...[
                      const SizedBox(width: 4),
                      for (final m in [('all', 'All Mode'), ('auto', 'UPI Auto'), ('manual', 'Manual')])
                        ChoiceChip(
                          label: Text(
                            m.$2,
                            style: TextStyle(fontSize: 11, color: _modeFilter == m.$1 ? Colors.white : AppColors.textDark),
                          ),
                          selected: _modeFilter == m.$1,
                          selectedColor: AppColors.success,
                          onSelected: (_) {
                            setState(() => _modeFilter = m.$1);
                            _load();
                          },
                        ),
                    ],
                  ],
                )
              else
                Text('${widget.title} (${_rows.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              if (_kind == 'markets')
                ElevatedButton.icon(
                  onPressed: () => _openMarketDialog(),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Game'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 850),
              child: _buildDynamicTable(),
            ),
          ),
        ],
      ),
    );
  }

  Table _buildDynamicTable() {
    if (_kind == 'deposit' || _kind == 'withdraw') {
      return Table(
        border: TableBorder.all(color: AppColors.borderLight, width: 1),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
            children: [_th('#'), _th('User'), _th('Mobile'), _th('Method'), _th('Amount'), _th('Detail'), _th('Status'), _th('Action')],
          ),
          if (_rows.isEmpty)
            TableRow(children: [_td('-'), _td('No records found'), _td('-'), _td('-'), _td('-'), _td('-'), _td('-'), _td('-')])
          else
            ..._rows.map((r) {
            final id = int.tryParse('${r['id']}') ?? 0;
            final uid = int.tryParse('${r['user_id'] ?? 0}') ?? 0;
            final pending = r['status'] == 'pending';
            return TableRow(children: [
              _td('$id'),
              _tdWidget(MouseRegion(
                cursor: SystemMouseCursors.click,
                child: InkWell(
                  onTap: (uid > 0 && widget.onOpenUser != null) ? () => widget.onOpenUser!(uid) : null,
                  child: Text(
                    '${r['user_name'] ?? ''}',
                    style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w500),
                  ),
                ),
              )),
              _tdWidget(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${r['mobile'] ?? ''}', style: const TextStyle(fontSize: 13)),
                  const SizedBox(width: 5),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: InkWell(
                      onTap: () => openExternalUrl('https://api.whatsapp.com/send?phone=91${r['mobile'] ?? ''}'),
                      child: const WhatsAppIcon(size: 16),
                    ),
                  ),
                ],
              )),
              _td('${r['method'] ?? ''}'),
              _td('₹${r['amount'] ?? 0}'),
              _td('${r['txn_ref'] ?? r['payout_detail'] ?? '-'}'),
              _td('${r['status'] ?? ''}'),
              _tdWidget(
                pending
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ElevatedButton(
                            onPressed: () => _processWallet(id, 'approve'),
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 8)),
                            child: const Text('Approve', style: TextStyle(fontSize: 11.5)),
                          ),
                          const SizedBox(width: 6),
                          ElevatedButton(
                            onPressed: () => _processWallet(id, 'reject'),
                            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 8)),
                            child: const Text('Reject', style: TextStyle(fontSize: 11.5)),
                          ),
                        ],
                      )
                    : Text('${r['processed_at'] ?? ''}', style: const TextStyle(fontSize: 12)),
              ),
            ]);
          }),
        ],
      );
    }

    if (_kind == 'markets') {
      return Table(
        border: TableBorder.all(color: AppColors.borderLight, width: 1),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
            children: [_th('#'), _th('Game Name'), _th('Open Time'), _th('Close Time'), _th('Result'), _th('Status'), _th('Active'), _th('Action')],
          ),
          if (_rows.isEmpty)
            TableRow(children: [_td('-'), _td('No games found'), _td('-'), _td('-'), _td('-'), _td('-'), _td('-'), _td('-')])
          else
            ..._rows.map((m) => TableRow(children: [
                _td('${m['id']}'),
                _td('${m['name']}'),
                _td('${m['open_time']}'),
                _td('${m['close_time']}'),
                _td('${m['result_display'] ?? '*** - ** - ***'}'),
                _td('${m['status_label'] ?? (m['is_open_for_betting'] == true ? 'Market Running' : 'Market Close')}'),
                _td((m['is_active'] == 1 || m['is_active'] == true) ? 'Yes' : 'No'),
                _tdWidget(ElevatedButton(
                  onPressed: () => _openMarketDialog(m),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  child: const Text('Edit', style: TextStyle(fontSize: 12)),
                )),
              ])),
        ],
      );
    }

    if (_kind == 'rates') {
      return Table(
        border: TableBorder.all(color: AppColors.borderLight, width: 1),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
            children: [_th('#'), _th('Game Type'), _th('Min Bid'), _th('Winning Rate'), _th('Action')],
          ),
          if (_rows.isEmpty)
            TableRow(children: [_td('-'), _td('No game rates found'), _td('-'), _td('-'), _td('-')])
          else
            ..._rows.map((r) => TableRow(children: [
                _td('${r['id']}'),
                _td('${r['title']}'),
                _td('${r['min_bid']}'),
                _td('${r['base_amount']} - ${r['payout_amount']}'),
                _tdWidget(ElevatedButton(
                  onPressed: () => _openRateDialog(r),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                  child: const Text('Edit', style: TextStyle(fontSize: 12)),
                )),
              ])),
        ],
      );
    }

    // Bid / Winning Report
    final isWinReport = widget.title.toLowerCase().contains('winning');
    return Table(
      border: TableBorder.all(color: AppColors.borderLight, width: 1),
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
          children: isWinReport
              ? [_th('#'), _th('Date'), _th('User'), _th('Mobile'), _th('Game'), _th('Game Type'), _th('Session'), _th('Number'), _th('Amount'), _th('Wonamount')]
              : [_th('#'), _th('Date'), _th('Name'), _th('Mobile'), _th('Game Name'), _th('Game Type'), _th('Session'), _th('Number'), _th('Points'), _th('Status')],
        ),
        if (_rows.isEmpty)
          TableRow(children: [
            _td('-'),
            _td('-'),
            _td('No records found'),
            _td('-'),
            _td('-'),
            _td('-'),
            _td('-'),
            _td('-'),
            _td('-'),
            _td('-'),
          ])
        else
          ..._rows.map((b) {
            final uid = int.tryParse('${b['user_id'] ?? 0}') ?? 0;
            final mobile = '${b['mobile'] ?? ''}';
            return TableRow(children: [
              _td('${b['id']}'),
              _td('${b['bid_date'] ?? ''}'),
              _tdWidget(MouseRegion(
                cursor: SystemMouseCursors.click,
                child: InkWell(
                  onTap: (uid > 0 && widget.onOpenUser != null) ? () => widget.onOpenUser!(uid) : null,
                  child: Text(
                    '${b['user_name'] ?? ''}',
                    style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w500),
                  ),
                ),
              )),
              _tdWidget(Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(mobile, style: const TextStyle(fontSize: 12.5)),
                  const SizedBox(width: 5),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: InkWell(
                      onTap: () => openExternalUrl('https://api.whatsapp.com/send?phone=91$mobile'),
                      child: const WhatsAppIcon(size: 15),
                    ),
                  ),
                ],
              )),
              _td('${b['market_name'] ?? ''}'),
              _td('${b['mode_key'] ?? ''}'),
              _td('${b['session'] ?? ''}'),
              _td('${b['number_val'] ?? ''}'),
              _td('₹${b['points'] ?? 0}'),
              _td(isWinReport ? '₹${b['won_amount'] ?? 0}' : '${b['status'] ?? ''}'),
            ]);
          }),
      ],
    );
  }

  Widget _th(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  Widget _td(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Text(text, style: const TextStyle(fontSize: 13)),
      );

  Widget _tdWidget(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: child,
      );
}
