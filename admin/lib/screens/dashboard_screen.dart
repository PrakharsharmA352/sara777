import 'package:flutter/material.dart';

import '../data/static_dashboard_data.dart';
import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_cards.dart';
import '../widgets/dashboard_sections.dart';
import '../widgets/sidebar_menu.dart';
import '../widgets/top_header.dart';
import 'change_password_screen.dart';
import 'customer_sell_report_screen.dart';
import 'declare_result_screen.dart';
import 'game_numbers_screen.dart';
import 'generic_module_screen.dart';
import 'settings_screens.dart';
import 'user_detail_screen.dart';
import 'user_management_screen.dart';
import 'winning_prediction_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _activeMenu = 'Dashboard';
  String _userFilter = 'all';
  int? _selectedUserId;
  int _refreshTick = 0;
  String? _moduleDate;
  String? _moduleStatus;
  String? _moduleMode;
  bool _sidebarCollapsed = false;

  bool _loading = true;
  Map<String, dynamic> _kpis = const {};
  List<Map<String, dynamic>> _markets = [];
  List<dynamic> _singleAnk = List.filled(10, 0);
  List<dynamic> _singleAnkCounts = List.filled(10, 0);
  Map<String, dynamic> _financialSummary = const {};
  List<Map<String, dynamic>> _recentDeposits = [];
  int _overdueResultsCount = 0;

  String _dateFilter = DateTime.now().toIso8601String().split('T').first;
  int _marketFilter = 0;
  String _sessionFilter = 'open';

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    try {
      final data = await AdminApi.instance.get('/admin/dashboard', query: {
        'date': _dateFilter,
        if (_marketFilter > 0) 'market_id': '$_marketFilter',
        'session': _sessionFilter,
      });
      if (data is Map && mounted) {
        setState(() {
          _kpis = Map<String, dynamic>.from((data['kpis'] as Map?) ?? {});
          _markets = ((data['markets'] as List?) ?? []).cast<Map<String, dynamic>>();
          _singleAnk = (data['single_ank'] as List?) ?? List.filled(10, 0);
          _singleAnkCounts = (data['single_ank_counts'] as List?) ?? List.filled(10, 0);
          _financialSummary = Map<String, dynamic>.from((data['financial_summary'] as Map?) ?? {});
          _recentDeposits = ((data['recent_deposits'] as List?) ?? []).cast<Map<String, dynamic>>();
          _overdueResultsCount = int.tryParse('${data['overdue_results_count'] ?? 0}') ?? 0;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load dashboard: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _selectMenu(String title) {
    setState(() {
      _activeMenu = title;
      _selectedUserId = null;
      _moduleDate = null;
      _moduleStatus = null;
      _moduleMode = null;
      if (title == 'User Management') _userFilter = 'all';
    });
    if (title == 'Dashboard') _loadDashboard();
  }

  Future<void> _refresh() async {
    if (_selectedUserId == null && _activeMenu == 'Dashboard') {
      await _loadDashboard();
    } else {
      setState(() => _refreshTick++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 992;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.pageBg,
      drawer: isDesktop
          ? null
          : Drawer(
              width: 250,
              child: SidebarMenu(
                activeTitle: _activeMenu,
                onSelect: (title) {
                  _selectMenu(title);
                  Navigator.of(context).pop();
                },
              ),
            ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isDesktop && !_sidebarCollapsed) SidebarMenu(activeTitle: _activeMenu, onSelect: _selectMenu),
          Expanded(
            child: Column(
              children: [
                TopHeader(
                  onMenuTap: () {
                    if (isDesktop) {
                      setState(() => _sidebarCollapsed = !_sidebarCollapsed);
                    } else {
                      _scaffoldKey.currentState?.openDrawer();
                    }
                  },
                  onHomeTap: () => _selectMenu('Dashboard'),
                  onChangePasswordTap: () => _selectMenu('Change Password'),
                  onRefreshTap: _refresh,
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _refresh,
                    child: CustomScrollView(
                      // New page, new scroll position.
                      key: ValueKey('$_activeMenu|$_selectedUserId'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: EdgeInsets.all(screenWidth < 600 ? 12 : kGap),
                          sliver: SliverToBoxAdapter(child: _buildActiveScreen()),
                        ),
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: double.infinity,
                              height: 60,
                              color: AppColors.footerBg,
                              padding: const EdgeInsets.symmetric(horizontal: kGap),
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${DateTime.now().year} © Sara777.',
                                style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openUsersFiltered(String filter) {
    setState(() {
      _activeMenu = 'User Management';
      _userFilter = filter;
      _selectedUserId = null;
    });
  }

  void _openUserDetail(int userId) {
    setState(() {
      _activeMenu = 'User Management';
      _selectedUserId = userId;
    });
  }

  Widget _buildActiveScreen() {
    if (_selectedUserId != null && _selectedUserId! > 0) {
      return UserDetailScreen(
        key: ValueKey('user_${_selectedUserId!}_$_refreshTick'),
        userId: _selectedUserId!,
        onBack: () => setState(() => _selectedUserId = null),
      );
    }

    switch (_activeMenu) {
      case 'Dashboard':
        return _buildDashboardContent();
      case 'Change Password':
        return ChangePasswordScreen(key: ValueKey('cp_$_refreshTick'));
      case 'User Management':
        return UserManagementScreen(
          key: ValueKey('users_${_userFilter}_$_refreshTick'),
          initialFilter: _userFilter,
          onOpenUser: _openUserDetail,
        );
      case 'Declare Result':
      case 'Galidesawar Declare Result':
        return DeclareResultScreen(
          key: ValueKey('declare_${_activeMenu}_$_refreshTick'),
        );
      case 'Customer Sell Report':
        return CustomerSellReportScreen(key: ValueKey('sell_$_refreshTick'));
      case 'Winning Prediction':
        return WinningPredictionScreen(key: ValueKey('predict_$_refreshTick'));
      case 'Game Numbers':
        return GameNumbersScreen(key: ValueKey('gnum_$_refreshTick'));
      case 'Main Settings':
      case 'Contact Settings':
      case 'How To Play':
      case 'Slider Images':
      case 'Withdraw Days':
        return AdminSettingsScreen(
          key: ValueKey('set_${_activeMenu}_$_refreshTick'),
          title: _activeMenu,
        );
      default:
        return GenericModuleScreen(
          key: ValueKey('$_activeMenu|${_moduleDate ?? ''}|${_moduleStatus ?? ''}|${_moduleMode ?? ''}|$_refreshTick'),
          title: _activeMenu,
          onOpenUser: _openUserDetail,
          initialDate: _moduleDate,
          initialStatus: _moduleStatus,
          initialMode: _moduleMode,
        );
    }
  }

  Widget _buildDashboardContent() {
    String kpi(String key) => '${_kpis[key] ?? 0}';
    final kpis = [
      ('Users', 'users', Bx.user, 'all'),
      ('Today Registration', 'today_registration', Bx.tag, 'today_reg'),
      ('Today New Users Deposit', 'today_new_users_deposit', Bx.userCheck, 'today_new_deposit'),
      ('Players ( Today )', 'players_today', Bx.tag, 'players_today'),
      ('Login ( Today )', 'login_today', Bx.tag, 'login_today'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkPageTitle(
          title: 'Dashboard',
          parent: 'Dashboards',
          current: 'Dashboard',
          trailing: _loading
              ? const Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              : null,
        ),
        if (_overdueResultsCount > 0) ...[_buildOverdueAlert(), const SizedBox(height: kGap)],
        WelcomeBannerCard(
          approvedUsers: int.tryParse('${_kpis['approved_users'] ?? _kpis['users'] ?? 0}') ?? 0,
          unapprovedUsers: int.tryParse(kpi('unapproved_users')) ?? 0,
          onApprovedTap: () => _openUsersFiltered('approved'),
          onUnapprovedTap: () => _openUsersFiltered('unapproved'),
        ),
        const SizedBox(height: kGap),
        _equalRows(
          gap: kGap,
          columnsFor: (w) => w < 440 ? 1 : (w < 640 ? 2 : (w < 820 ? 3 : 4)),
          children: [
            for (final k in kpis)
              KpiStatCard(
                data: KpiCardData(label: k.$1, value: kpi(k.$2), icon: k.$3),
                onTap: () => _openUsersFiltered(k.$4),
              ),
          ],
        ),
        const SizedBox(height: kGap),
        SingleAnkFilterCard(
          markets: _markets,
          onApply: (marketId, session) {
            _marketFilter = marketId;
            _sessionFilter = session;
            _loadDashboard();
          },
        ),
        const SizedBox(height: kGap),
        _equalRows(
          gap: 16,
          columnsFor: (w) => w < 440 ? 2 : (w < 640 ? 3 : 5),
          children: [
            for (var i = 0; i < 10; i++)
              SingleAnkCard(
                ankNumber: i,
                totalBids: i < _singleAnkCounts.length ? int.tryParse('${_singleAnkCounts[i]}') ?? 0 : 0,
                totalBidAmount: i < _singleAnk.length ? (double.tryParse('${_singleAnk[i]}') ?? 0).round() : 0,
              ),
          ],
        ),
        const SizedBox(height: kGap),
        GameReportFilterCard(
          markets: _markets,
          onApply: (date, marketId) {
            _dateFilter = date;
            _marketFilter = marketId;
            _loadDashboard();
          },
        ),
        const SizedBox(height: kGap),
        FinancialSummaryAndHistoryCard(
          summary: _financialSummary,
          recentDeposits: _recentDeposits,
          selectedDate: _dateFilter,
          onNavigate: (title, {date, status, mode}) => setState(() {
            _activeMenu = title;
            _selectedUserId = null;
            _moduleDate = date;
            _moduleStatus = status;
            _moduleMode = mode;
          }),
          onUserTap: _openUserDetail,
        ),
      ],
    );
  }

  Widget _buildOverdueAlert() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE1E1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFFCD2D2)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$_overdueResultsCount game session(s) passed scheduled time without a declared result.',
              style: const TextStyle(fontSize: 13, color: Color(0xFF924040)),
            ),
          ),
          const SizedBox(width: 12),
          SkButton('Declare Now', small: true, color: AppColors.danger, onPressed: () => _selectMenu('Declare Result')),
        ],
      ),
    );
  }

  /// Grid whose cards share the height of the tallest card in their row.
  Widget _equalRows({
    required double gap,
    required int Function(double width) columnsFor,
    required List<Widget> children,
  }) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = columnsFor(c.maxWidth);
        return Column(
          children: [
            for (var i = 0; i < children.length; i += cols) ...[
              if (i > 0) SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var j = 0; j < cols; j++) ...[
                      if (j > 0) SizedBox(width: gap),
                      Expanded(child: i + j < children.length ? children[i + j] : const SizedBox.shrink()),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
