import 'package:flutter/material.dart';

import '../data/static_dashboard_data.dart';
import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_cards.dart';
import '../widgets/dashboard_sections.dart';
import '../widgets/sidebar_menu.dart';
import '../widgets/top_header.dart';
import 'declare_result_screen.dart';
import 'generic_module_screen.dart';
import 'satta_sync_screen.dart';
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
  bool _sidebarCollapsed = false;

  bool _loading = true;
  Map<String, dynamic> _kpis = const {};
  List<Map<String, dynamic>> _markets = [];
  List<dynamic> _singleAnk = List.filled(10, 0);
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

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 992;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.pageBg,
      drawer: isDesktop
          ? null
          : Drawer(
              child: SidebarMenu(
                activeTitle: _activeMenu,
                onSelect: (title) {
                  setState(() => _activeMenu = title);
                  Navigator.of(context).pop();
                  if (title == 'Dashboard') _loadDashboard();
                },
              ),
            ),
      body: Row(
        children: [
          if (isDesktop && !_sidebarCollapsed)
            SidebarMenu(
              activeTitle: _activeMenu,
              onSelect: (title) {
                setState(() => _activeMenu = title);
                if (title == 'Dashboard') _loadDashboard();
              },
            ),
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
                  onHomeTap: () {
                    setState(() => _activeMenu = 'Dashboard');
                    _loadDashboard();
                  },
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 12 : 24),
                          child: _buildActiveScreen(),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          color: AppColors.footerBg,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                          child: const Text(
                            '2026 © Sara777.',
                            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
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

  Widget _buildActiveScreen() {
    switch (_activeMenu) {
      case 'Dashboard':
        return _buildDashboardContent();
      case 'Live API Sync':
        return const SattaSyncScreen();
      case 'User Management':
        return const UserManagementScreen();
      case 'Declare Result':
        return const DeclareResultScreen();
      case 'Winning Prediction':
        return const WinningPredictionScreen();
      default:
        return GenericModuleScreen(
          key: ValueKey(_activeMenu),
          title: _activeMenu,
          category: 'Dashboards',
        );
    }
  }

  Widget _buildDashboardContent() {
    final kpiList = <KpiCardData>[
      KpiCardData(label: 'Users', value: '${_kpis['users'] ?? 0}', icon: Icons.person_outline),
      KpiCardData(
          label: 'Today Registration',
          value: '${_kpis['today_registration'] ?? 0}',
          icon: Icons.local_offer_outlined),
      KpiCardData(
          label: 'Today New Users Deposit',
          value: '${_kpis['today_new_users_deposit'] ?? 0}',
          icon: Icons.how_to_reg_outlined),
      KpiCardData(
          label: 'Players ( Today )',
          value: '${_kpis['players_today'] ?? 0}',
          icon: Icons.local_offer_outlined),
      KpiCardData(
          label: 'Login ( Today )',
          value: '${_kpis['login_today'] ?? 0}',
          icon: Icons.local_offer_outlined),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'DASHBOARD',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textDark),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(right: 12),
                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _loadDashboard,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
                const Text('Dashboards  /  Dashboard', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ],
            ),
          ],
        ),
        if (_overdueResultsCount > 0) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5F5),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.danger.withValues(alpha: 0.45)),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '$_overdueResultsCount game session(s) passed scheduled time without a declared result.',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.danger),
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: () => setState(() => _activeMenu = 'Declare Result'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  child: const Text('Declare Now', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        WelcomeBannerCard(
          totalUsers: int.tryParse('${_kpis['users'] ?? 0}') ?? 0,
          activePlayers: int.tryParse('${_kpis['players_today'] ?? 0}') ?? 0,
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            int cols = 4;
            if (width < 600) {
              cols = 1;
            } else if (width < 950) {
              cols = 2;
            }
            final itemWidth = (width - (cols - 1) * 16) / cols;

            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: kpiList
                  .map((card) => SizedBox(width: itemWidth, child: KpiStatCard(data: card)))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 20),
        SingleAnkFilterCard(
          markets: _markets,
          onApply: (marketId, session) {
            _marketFilter = marketId;
            _sessionFilter = session;
            _loadDashboard();
          },
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            int cols = 5;
            if (width < 550) {
              cols = 2;
            } else if (width < 900) {
              cols = 3;
            }
            final itemWidth = (width - (cols - 1) * 16) / cols;

            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: List.generate(10, (i) {
                final amt = (i < _singleAnk.length)
                    ? (double.tryParse('${_singleAnk[i]}') ?? 0).round()
                    : 0;
                return SizedBox(
                  width: itemWidth,
                  child: SingleAnkCard(ankNumber: i, totalBidAmount: amt),
                );
              }),
            );
          },
        ),
        const SizedBox(height: 20),
        GameReportFilterCard(
          markets: _markets,
          onApply: (date, marketId) {
            _dateFilter = date;
            _marketFilter = marketId;
            _loadDashboard();
          },
        ),
        const SizedBox(height: 20),
        FinancialSummaryAndHistoryCard(
          summary: _financialSummary,
          recentDeposits: _recentDeposits,
          onNavigate: (title) => setState(() => _activeMenu = title),
        ),
      ],
    );
  }
}
