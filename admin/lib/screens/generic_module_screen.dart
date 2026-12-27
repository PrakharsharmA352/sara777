import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_cards.dart';

/// Dynamic module screen handling Wallet Requests, Bid Reports, Bid Revert,
/// Game Names, Game Rates, Settings, and Notifications against PHP API.
class GenericModuleScreen extends StatefulWidget {
  final String title;
  final String category;
  final void Function(int userId)? onOpenUser;

  const GenericModuleScreen({
    super.key,
    required this.title,
    required this.category,
    this.onOpenUser,
  });

  @override
  State<GenericModuleScreen> createState() => _GenericModuleScreenState();
}

class _GenericModuleScreenState extends State<GenericModuleScreen> {
  final _dateCtrl = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic> _settings = {};

  // For Send Notification
  final _notifTitleCtrl = TextEditingController();
  final _notifBodyCtrl = TextEditingController();

  // For Bid Revert
  List<Map<String, dynamic>> _markets = [];
  int _revertMarketId = 0;
  String _revertSession = 'open';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _notifTitleCtrl.dispose();
    _notifBodyCtrl.dispose();
    super.dispose();
  }

  String get _kind {
    final l = widget.title.toLowerCase();
    if (l.contains('withdraw')) return 'withdraw';
    if (l.contains('fund') || l.contains('deposit')) return 'deposit';
    if (l.contains('bid revert')) return 'revert';
    if (l.contains('game name')) return 'markets';
    if (l.contains('rates')) return 'rates';
    if (l.contains('settings') || l.contains('how to play')) return 'settings';
    if (l.contains('notification')) return 'notifications';
    return 'bids';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = AdminApi.instance;
      switch (_kind) {
        case 'deposit':
          final d = await api.get('/admin/wallet-requests', query: {'type': 'deposit'});
          _rows = ((d as List?) ?? []).cast<Map<String, dynamic>>();
          break;
        case 'withdraw':
          final w = await api.get('/admin/wallet-requests', query: {'type': 'withdraw'});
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
          final query = <String, String>{'date': _dateCtrl.text.trim()};
          if (widget.title.toLowerCase().contains('winning')) {
            query['status'] = 'won';
          }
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
        else if (_kind == 'notifications')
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
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          SizedBox(
            width: 180,
            child: TextField(
              controller: _dateCtrl,
              decoration: const InputDecoration(labelText: 'Result Date (YYYY-MM-DD)', isDense: true),
            ),
          ),
          SizedBox(
            width: 240,
            child: DropdownButtonFormField<int>(
              initialValue: _revertMarketId > 0 ? _revertMarketId : null,
              isExpanded: true,
              items: _markets
                  .map((m) => DropdownMenuItem(value: int.tryParse('${m['id']}'), child: Text('${m['name']}')))
                  .toList(),
              onChanged: (v) => setState(() => _revertMarketId = v ?? 0),
            ),
          ),
          SizedBox(
            width: 130,
            child: DropdownButtonFormField<String>(
              initialValue: _revertSession,
              items: const [
                DropdownMenuItem(value: 'open', child: Text('Open')),
                DropdownMenuItem(value: 'close', child: Text('Close')),
              ],
              onChanged: (v) => setState(() => _revertSession = v ?? 'open'),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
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
            child: const Text('Revert Bids'),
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
    return Column(
      children: [
        Container(
          decoration: skoteCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Send Broadcast Notification', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              TextField(controller: _notifTitleCtrl, decoration: const InputDecoration(labelText: 'Title')),
              const SizedBox(height: 10),
              TextField(controller: _notifBodyCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Message')),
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
                child: const Text('Send'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: skoteCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Recent Notifications', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              for (final n in _rows)
                ListTile(
                  title: Text('${n['title'] ?? ''}'),
                  subtitle: Text('${n['body'] ?? ''}'),
                  trailing: Text('${n['created_at'] ?? ''}', style: const TextStyle(fontSize: 12)),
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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _dateCtrl,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _load,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                      child: const Text('Filter'),
                    ),
                  ],
                )
              else
                Text('${widget.title} (${_rows.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              if (_kind == 'markets')
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () async {
                        try {
                          final res = await AdminApi.instance.post('/admin/satta-sync/run');
                          _toast('Synced ${res['markets_synced'] ?? 0} markets, ${res['results_updated'] ?? 0} results');
                          _load();
                        } catch (e) {
                          _toast('$e');
                        }
                      },
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white),
                      icon: const Icon(Icons.sync_rounded, size: 16),
                      label: const Text('Sync Live API'),
                    ),
                    ElevatedButton(
                      onPressed: () => _openMarketDialog(),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                      child: const Text('Add Game'),
                    ),
                  ],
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
              _td('${r['mobile'] ?? ''}'),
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
          ..._rows.map((m) => TableRow(children: [
                _td('${m['id']}'),
                _td('${m['name']}'),
                _td('${m['open_time']}'),
                _td('${m['close_time']}'),
                _td('${m['result_display'] ?? '*** - ** - ***'}'),
                _td('${m['status_label'] ?? (m['is_open_for_betting'] == true ? 'Betting Open' : 'Market Close')}'),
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
    return Table(
      border: TableBorder.all(color: AppColors.borderLight, width: 1),
      children: [
        TableRow(
          decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
          children: [_th('#'), _th('User'), _th('Game Name'), _th('Session'), _th('Mode'), _th('Number'), _th('Points'), _th('Won'), _th('Status')],
        ),
        ..._rows.map((b) {
              final uid = int.tryParse('${b['user_id'] ?? 0}') ?? 0;
              return TableRow(children: [
                _td('${b['id']}'),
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
                _td('${b['market_name'] ?? ''}'),
                _td('${b['session'] ?? ''}'),
                _td('${b['mode_key'] ?? ''}'),
                _td('${b['number_val'] ?? ''}'),
                _td('₹${b['points'] ?? 0}'),
                _td('₹${b['won_amount'] ?? 0}'),
                _td('${b['status'] ?? ''}'),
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
