import 'dart:async';

import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import '../widgets/skote_kit.dart';

class UserManagementScreen extends StatefulWidget {
  final String initialFilter;

  /// The day of the filters that need one; today when null.
  final String? date;
  final void Function(int userId)? onOpenUser;

  const UserManagementScreen({
    super.key,
    this.initialFilter = 'all',
    this.date,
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
  int _request = 0;
  late String _filter;
  List<Map<String, dynamic>> _users = [];

  Timer? _debounce;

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
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() => _loading = true);
    try {
      final data = await AdminApi.instance.get('/admin/users', query: {
        'q': _searchController.text.trim(),
        'filter': _filter,
        if (widget.date != null) 'date': widget.date!,
        'page': '$_page',
        'limit': '25',
      });
      // A slower, older search must not replace a newer one.
      if (data is Map && mounted && request == _request) {
        setState(() {
          _total = int.tryParse('${data['total'] ?? 0}') ?? 0;
          _users = ((data['items'] as List?) ?? []).cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkPageTitle(
          title: 'User List',
          parent: 'Dashboard',
          trailing: SkButton('Download Excel', onPressed: _exportCsv),
        ),
        SkCard(
          bottom: 22,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: isPhone(context) ? Alignment.center : Alignment.centerRight,
                child: SkTableSearch(
                  _searchController,
                  onChanged: (_) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 400), () => _goTo(1));
                  },
                ),
              ),
              const SizedBox(height: 14.5),
              // Keep the rows on screen while the next page or search loads.
              Opacity(
                opacity: _loading ? 0.5 : 1,
                child: SkTable(
                  minWidth: 760,
                  striped: false,
                  sortable: true,
                  headers: const ['#', 'User Name', 'Mobile', 'Date', 'Balance', 'Bet', 'Status', 'Action'],
                  empty: _loading ? 'Loading...' : 'No data available in table',
                  rows: [for (final (i, u) in _users.indexed) _row(i, u)],
                ),
              ),
              const SizedBox(height: 9),
              SkPager(page: _page, pageSize: 25, total: _total, onPage: _goTo),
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
      SkCell.text(fmtDayCell(context, u['created_at']), u['created_at']),
      SkCell(
        Text(fmtNum(u['wallet_balance']), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        u['wallet_balance'],
      ),
      _toggleButton(on('can_bet'), () => _toggle(id, 'can_bet')),
      _toggleButton(on('is_active'), () => _toggle(id, 'is_active')),
      Tooltip(
        message: 'View User Details',
        child: InkWell(onTap: open, child: const Icon(Bx.eye, size: 19, color: AppColors.primary)),
      ),
    ];
  }

  SkCell _toggleButton(bool active, VoidCallback onTap) => SkCell(
        SkButton(
          active ? 'Yes' : 'No',
          size: SkSize.tiny,
          outline: true,
          color: active ? AppColors.success : AppColors.danger,
          onPressed: onTap,
        ),
        active ? 'Yes' : 'No',
      );
}
