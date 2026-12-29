import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/skote_kit.dart';

class UserManagementScreen extends StatefulWidget {
  final String initialFilter;
  final void Function(int userId)? onOpenUser;

  const UserManagementScreen({
    super.key,
    this.initialFilter = 'all',
    this.onOpenUser,
  });

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  final _searchController = TextEditingController();
  bool _loading = true;
  int _page = 1;
  int _total = 0;
  late String _filter;
  List<Map<String, dynamic>> _users = [];

  static const _filters = [
    ('all', 'All Users'),
    ('approved', 'Approved'),
    ('unapproved', 'Unapproved'),
    ('today_reg', 'Today Reg'),
    ('today_new_deposit', 'Today New Deposit'),
    ('players_today', 'Players Today'),
    ('login_today', 'Login Today'),
  ];

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
    _load();
  }

  @override
  void didUpdateWidget(covariant UserManagementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter) {
      _filter = widget.initialFilter;
      _page = 1;
      _load();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await AdminApi.instance.get('/admin/users', query: {
        'q': _searchController.text.trim(),
        'filter': _filter,
        'page': '$_page',
        'limit': '25',
      });
      if (data is Map && mounted) {
        setState(() {
          _total = int.tryParse('${data['total'] ?? 0}') ?? 0;
          _users = ((data['items'] as List?) ?? []).cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(int id, String field) async {
    try {
      await AdminApi.instance.patch('/admin/users/$id/toggle', {'field': field});
      _toast(field == 'can_bet' ? 'Betting status updated' : 'User active status updated');
      await _load();
    } catch (e) {
      _toast('$e');
    }
  }

  void _exportCsv() {
    if (_users.isEmpty) {
      _toast('No users to export');
      return;
    }
    String esc(Object? v) => '"${('${v ?? ''}').replaceAll('"', '""')}"';
    final buf = StringBuffer('ID,Name,Mobile,Email,Balance,Can Bet,Active,Created At\n');
    for (final u in _users) {
      buf.writeln([
        esc(u['id']),
        esc(u['name']),
        esc(u['mobile']),
        esc(u['email']),
        esc(u['wallet_balance']),
        esc((u['can_bet'] == 1 || u['can_bet'] == true) ? 'Yes' : 'No'),
        esc((u['is_active'] == 1 || u['is_active'] == true) ? 'Yes' : 'No'),
        esc(u['created_at']),
      ].join(','));
    }
    final date = DateTime.now().toIso8601String().split('T').first;
    downloadCsvFile('sara777_users_${_filter}_$date.csv', buf.toString());
    _toast('Exported ${_users.length} users to CSV');
  }

  Future<void> _openAdjustDialog(Map<String, dynamic> user) async {
    final amtCtrl = TextEditingController();
    final remarkCtrl = TextEditingController(text: 'Admin manual adjustment');
    String direction = 'credit';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('${user['name']} (₹${fmtNum(user['wallet_balance'])})'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SkField(
                  'Type',
                  SkSelect<String>(
                    value: direction,
                    items: const [('credit', 'Credit (+)'), ('debit', 'Debit (-)')],
                    onChanged: (v) => setDlg(() => direction = v ?? 'credit'),
                  ),
                ),
                const SizedBox(height: 16),
                SkField('Amount (₹)', SkInput(amtCtrl, hint: 'Enter amount', number: true)),
                const SizedBox(height: 16),
                SkField('Remark', SkInput(remarkCtrl)),
              ],
            ),
          ),
          actions: [
            SkButton('Close', color: AppColors.textMuted, onPressed: () => Navigator.of(ctx).pop()),
            ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                Navigator.of(ctx).pop();
                try {
                  await AdminApi.instance.post('/admin/users/${user['id']}/adjust-balance', {
                    'direction': direction,
                    'amount': amt,
                    'remark': remarkCtrl.text.trim(),
                  });
                  _toast('Balance updated');
                  _load();
                } catch (e) {
                  _toast('$e');
                }
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _goTo(int page) {
    _page = page;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final lastPage = (_total / 25).ceil().clamp(1, 1 << 30);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkPageTitle(
          title: 'User List',
          parent: 'Dashboard',
          trailing: SkButton('Download Excel', onPressed: _exportCsv),
        ),
        SkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    SizedBox(
                      width: 200,
                      child: SkSelect<String>(
                        value: _filter,
                        items: _filters,
                        onChanged: (v) {
                          _filter = v ?? 'all';
                          _goTo(1);
                        },
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Search:', style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 180,
                          child: SkInput(_searchController, hint: 'Name or mobile', onSubmitted: (_) => _goTo(1)),
                        ),
                        const SizedBox(width: 6),
                        SkButton('Find', onPressed: () => _goTo(1)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
              else
                SkTable(
                  minWidth: 680,
                  striped: false,
                  headers: const ['#', 'User Name', 'Mobile', 'Date', 'Balance', 'Bet', 'Status', 'Action'],
                  empty: 'No users found',
                  rows: [for (final (i, u) in _users.indexed) _row(i, u)],
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Showing ${_users.length} of $_total users', style: const TextStyle(fontSize: 13)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SkButton('Previous',
                            outline: true, onPressed: _page > 1 && !_loading ? () => _goTo(_page - 1) : null),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('$_page / $lastPage', style: const TextStyle(fontSize: 13)),
                        ),
                        SkButton('Next',
                            outline: true, onPressed: _page < lastPage && !_loading ? () => _goTo(_page + 1) : null),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Object> _row(int i, Map<String, dynamic> u) {
    final id = int.tryParse('${u['id']}') ?? 0;
    bool on(String key) => u[key] == 1 || u[key] == true;
    final open = widget.onOpenUser == null ? null : () => widget.onOpenUser!(id);
    return [
      '${(_page - 1) * 25 + i + 1}',
      SkLink('${u['name'] ?? ''}', onTap: open),
      SkMobile('${u['mobile'] ?? ''}'),
      fmtDay(u['created_at']),
      Text(fmtNum(u['wallet_balance']), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      _toggleButton(on('can_bet'), () => _toggle(id, 'can_bet')),
      _toggleButton(on('is_active'), () => _toggle(id, 'is_active')),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _action('View User Details', Bx.eye, AppColors.primary, open),
          const SizedBox(width: 10),
          _action('Adjust Balance', Bx.wallet, AppColors.success, () => _openAdjustDialog(u)),
        ],
      ),
    ];
  }

  Widget _action(String tip, IconData icon, Color color, VoidCallback? onTap) => Tooltip(
        message: tip,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(3), child: Icon(icon, size: 19, color: color)),
        ),
      );

  Widget _toggleButton(bool active, VoidCallback onTap) => SkButton(
        active ? 'Yes' : 'No',
        small: true,
        outline: true,
        color: active ? AppColors.success : AppColors.danger,
        onPressed: onTap,
      );
}
