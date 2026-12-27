import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/dashboard_cards.dart';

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
          title: Text('${user['name']} (₹${user['wallet_balance']})'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: direction,
                items: const [
                  DropdownMenuItem(value: 'credit', child: Text('Credit (+)')),
                  DropdownMenuItem(value: 'debit', child: Text('Debit (-)')),
                ],
                onChanged: (v) => setDlg(() => direction = v ?? 'credit'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: remarkCtrl,
                decoration: const InputDecoration(labelText: 'Remark'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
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
              child: const Text('Apply'),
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
            const Text('USER LIST', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ElevatedButton.icon(
                  onPressed: _exportCsv,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: const Text('Download Excel', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded, size: 20)),
                const Text('Dashboard / User Management', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          decoration: skoteCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _filters.map((f) {
                  final selected = _filter == f.$1;
                  return ChoiceChip(
                    label: Text(
                      f.$2,
                      style: TextStyle(fontSize: 12, color: selected ? Colors.white : AppColors.textDark),
                    ),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    onSelected: (_) {
                      setState(() {
                        _filter = f.$1;
                        _page = 1;
                      });
                      _load();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Showing ${_users.length} of $_total users',
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Search:', style: TextStyle(fontSize: 13)),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 210,
                        child: TextField(
                          controller: _searchController,
                          onSubmitted: (_) {
                            _page = 1;
                            _load();
                          },
                          style: const TextStyle(fontSize: 13),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'Name or mobile',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          _page = 1;
                          _load();
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                        child: const Text('Find'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator()))
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 850),
                    child: Table(
                      border: TableBorder.all(color: AppColors.borderLight, width: 1),
                      columnWidths: const {
                        0: FixedColumnWidth(55),
                        1: FlexColumnWidth(2),
                        2: FlexColumnWidth(1.6),
                        3: FlexColumnWidth(1.6),
                        4: FlexColumnWidth(1.2),
                        5: FlexColumnWidth(1),
                        6: FlexColumnWidth(1),
                        7: FixedColumnWidth(90),
                      },
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
                          children: [
                            _th('#'),
                            _th('User Name'),
                            _th('Mobile'),
                            _th('Date'),
                            _th('Balance'),
                            _th('Bet'),
                            _th('Status'),
                            _th('Action'),
                          ],
                        ),
                        ..._users.map((u) {
                          final id = int.tryParse('${u['id']}') ?? 0;
                          final mobile = '${u['mobile'] ?? ''}';
                          final canBet = u['can_bet'] == 1 || u['can_bet'] == true;
                          final isActive = u['is_active'] == 1 || u['is_active'] == true;
                          return TableRow(
                            children: [
                              _td(Text('$id', style: const TextStyle(fontSize: 13))),
                              _td(MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: InkWell(
                                  onTap: widget.onOpenUser != null ? () => widget.onOpenUser!(id) : null,
                                  child: Text(
                                    '${u['name'] ?? ''}',
                                    style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              )),
                              _td(Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(mobile, style: const TextStyle(fontSize: 13)),
                                  const SizedBox(width: 6),
                                  MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: InkWell(
                                      onTap: () => openExternalUrl('https://api.whatsapp.com/send?phone=91$mobile'),
                                      child: const Icon(Icons.chat_rounded, size: 15, color: AppColors.whatsappGreen),
                                    ),
                                  ),
                                ],
                              )),
                              _td(Text('${u['created_at'] ?? ''}', style: const TextStyle(fontSize: 12.5))),
                              _td(Text('₹${u['wallet_balance'] ?? 0}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
                              _td(_toggleButton(canBet, () => _toggle(id, 'can_bet'))),
                              _td(_toggleButton(isActive, () => _toggle(id, 'is_active'))),
                              _td(Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'View User Details',
                                    constraints: const BoxConstraints(),
                                    padding: const EdgeInsets.only(right: 6),
                                    onPressed: widget.onOpenUser != null ? () => widget.onOpenUser!(id) : null,
                                    icon: const Icon(Icons.visibility_outlined, color: AppColors.primary, size: 19),
                                  ),
                                  IconButton(
                                    tooltip: 'Adjust Balance',
                                    constraints: const BoxConstraints(),
                                    padding: EdgeInsets.zero,
                                    onPressed: () => _openAdjustDialog(u),
                                    icon: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.success, size: 19),
                                  ),
                                ],
                              )),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Total $_total users (Page $_page)', style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton(
                        onPressed: _page > 1
                            ? () {
                                _page--;
                                _load();
                              }
                            : null,
                        child: const Text('Previous'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: (_page * 25) < _total
                            ? () {
                                _page++;
                                _load();
                              }
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _toggleButton(bool active, VoidCallback onTap) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: active ? AppColors.success : AppColors.danger,
          side: BorderSide(color: active ? AppColors.success : AppColors.danger),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          minimumSize: const Size(48, 28),
        ),
        child: Text(active ? 'Yes' : 'No', style: const TextStyle(fontSize: 12)),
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
