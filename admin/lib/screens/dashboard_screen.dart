import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/static_dashboard_data.dart';
import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/app_zoom.dart';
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
  String _activeMenu = 'Dashboard';
  String _userFilter = 'all';

  /// The day a dashboard box was opened for.
  String? _userDate;
  int? _selectedUserId;
  int _refreshTick = 0;
  String? _moduleDate;
  String? _moduleStatus;
  String? _moduleMode;
  bool _sidebarCollapsed = false;

  /// Below the desktop width the menu slides over the page instead of sitting beside it.
  bool _menuOpen = false;

  /// When Back was pressed on the dashboard; a second press soon after leaves.
  DateTime? _leaveAsked;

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
      // Choosing the open page again reloads it, like following the link again.
      if (_activeMenu == title) _refreshTick++;
      _activeMenu = title;
      _selectedUserId = null;
      _moduleDate = null;
      _moduleStatus = null;
      _moduleMode = null;
      _userFilter = 'all';
      _userDate = null;
    });
    if (title == 'Dashboard') _loadDashboard();
  }

  /// The browser's or phone's Back: closes what is open, then goes to the dashboard, and leaves only from there.
  void _goBack() {
    if (_menuOpen) {
      setState(() => _menuOpen = false);
    } else if (_selectedUserId != null && _activeMenu == 'User Management') {
      setState(() => _selectedUserId = null);
    } else {
      _selectMenu('Dashboard');
    }
  }

  bool get _atHome => _activeMenu == 'Dashboard' && _selectedUserId == null && !_menuOpen;

  Future<void> _refresh() async {
    if (_selectedUserId == null && _activeMenu == 'Dashboard') {
      await _loadDashboard();
    } else {
      setState(() => _refreshTick++);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (!_atHome) return _goBack();
          final now = DateTime.now();
          if (_leaveAsked != null && now.difference(_leaveAsked!) < const Duration(seconds: 3)) {
            SystemNavigator.pop();
            return;
          }
          _leaveAsked = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Press back again to leave'), duration: Duration(seconds: 3)),
          );
        },
        child: _buildShell(context),
      );

  Widget _buildShell(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 992;
    final sidebar = SidebarMenu(
      activeTitle: _activeMenu,
      overdueResults: _overdueResultsCount,
      onSelect: (title) {
        _menuOpen = false;
        _selectMenu(title);
      },
    );
    final header = TopHeader(
      compact: !isDesktop,
      onMenuTap: () => setState(() => isDesktop ? _sidebarCollapsed = !_sidebarCollapsed : _menuOpen = !_menuOpen),
      onHomeTap: () => _selectMenu('Dashboard'),
      onChangePasswordTap: () => _selectMenu('Change Password'),
    );

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.pageBg,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_sidebarCollapsed) sidebar,
            Expanded(child: Column(children: [header, Expanded(child: _buildPage())])),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Stack(children: [
        Positioned.fill(top: 70, child: _buildPage()),
        if (_menuOpen)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _menuOpen = false),
            ),
          ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          left: _menuOpen ? 0 : -250,
          top: 0,
          bottom: 0,
          child: ExcludeFocus(excluding: !_menuOpen, child: sidebar),
        ),
        // Over the menu, whose first item starts below it.
        Positioned(left: 0, right: 0, top: 0, child: header),
      ]),
    );
  }

  Widget _buildPage() => RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _refresh,
        // Pulling down while zoomed moves the view.
        notificationPredicate: (n) => n.depth == 0 && !PinchZoom.active.value,
        child: CustomScrollView(
          // New page, new scroll position.
          key: ValueKey('$_activeMenu|$_selectedUserId'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(kGap).copyWith(
                // The dashboard's title sits close under the header on phones.
                top: _activeMenu == 'Dashboard' && _selectedUserId == null && isPhone(context) ? 12 : kGap,
              ),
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
                    '${DateTime.now().year} ©Sara777.',
                    style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  void _openUsersFiltered(String filter) {
    setState(() {
      _activeMenu = 'User Management';
      _userFilter = filter;
      _userDate = _dateFilter;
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
      return SkWideOnPhone(
        child: UserDetailScreen(
          key: ValueKey('user_${_selectedUserId!}_$_refreshTick'),
          userId: _selectedUserId!,
          onBack: () => setState(() => _selectedUserId = null),
        ),
      );
    }

    final category = StaticDashboardData.categoryOf(_activeMenu);
    switch (_activeMenu) {
      case 'Dashboard':
        return _buildDashboardContent();
      case 'Change Password':
        return ChangePasswordScreen(key: ValueKey('cp_$_refreshTick'));
      case 'User Management':
        return UserManagementScreen(
          key: ValueKey('users_${_userFilter}_${_userDate}_$_refreshTick'),
          initialFilter: _userFilter,
          date: _userDate,
          onOpenUser: _openUserDetail,
        );
      case 'Declare Result':
      case 'Galidesawar Declare Result':
      case 'Starline Declare Result':
        return DeclareResultScreen(key: ValueKey('declare_${_activeMenu}_$_refreshTick'), category: category);
      case 'Customer Sell Report':
        return CustomerSellReportScreen(key: ValueKey('sell_$_refreshTick'));
      case 'Winning Prediction':
      case 'Galidesawar Winning Prediction':
      case 'Starline Winning Prediction':
        return WinningPredictionScreen(key: ValueKey('predict_${_activeMenu}_$_refreshTick'), category: category);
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
          category: category,
          onOpenUser: _openUserDetail,
          initialDate: _moduleDate,
          initialStatus: _moduleStatus,
          initialMode: _moduleMode,
        );
    }
  }

  Widget _buildDashboardContent() {
    final today = _dateFilter == isoToday();
    final day = today ? 'Today' : fmtDay(_dateFilter);
    String kpi(String key) => '${_kpis[key] ?? 0}';
    final kpis = [
      ('Users', 'users', Bx.user, 'all'),
      (today ? 'Today Registration' : 'Registration ( $day )', 'today_registration', Bx.tag, 'today_reg'),
      (
        today ? 'Today New Users Deposit' : 'New Users Deposit ( $day )',
        'today_new_users_deposit',
        Bx.userCheck,
        'today_new_deposit'
      ),
      ('Players ( $day )', 'players_today', Bx.tag, 'players_today'),
      ('Login ( $day )', 'login_today', Bx.tag, 'login_today'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isPhone(context)) const SizedBox(height: 20),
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
        WelcomeBannerCard(
          approvedUsers: int.tryParse('${_kpis['approved_users'] ?? _kpis['users'] ?? 0}') ?? 0,
          unapprovedUsers: int.tryParse(kpi('unapproved_users')) ?? 0,
          onApprovedTap: () => _openUsersFiltered('approved'),
          onUnapprovedTap: () => _openUsersFiltered('unapproved'),
        ),
        const SizedBox(height: kGap),
        _cardRows(
          gap: kGap,
          columns: isPhone(context) ? 1 : 4,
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
          date: _dateFilter,
          markets: _markets,
          onApply: (marketId, session) {
            _marketFilter = marketId;
            _sessionFilter = session;
            _loadDashboard();
          },
        ),
        const SizedBox(height: kGap),
        _cardRows(
          gap: 16,
          columns: isPhone(context) ? 1 : 5,
          children: [
            for (var i = 0; i < 10; i++)
              SingleAnkCard(
                ankNumber: i,
                totalBids: i < _singleAnkCounts.length ? int.tryParse('${_singleAnkCounts[i]}') ?? 0 : 0,
                totalBidAmount: i < _singleAnk.length ? (double.tryParse('${_singleAnk[i]}') ?? 0).round() : 0,
              ),
          ],
        ),
        const SizedBox(height: 16),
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

  Widget _cardRows({required double gap, required int columns, required List<Widget> children}) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i += columns) ...[
          if (i > 0) SizedBox(height: gap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) SizedBox(width: gap),
                Expanded(child: i + j < children.length ? children[i + j] : const SizedBox.shrink()),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
