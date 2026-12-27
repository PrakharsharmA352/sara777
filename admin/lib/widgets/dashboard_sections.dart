import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import 'dashboard_cards.dart';

class SingleAnkFilterCard extends StatefulWidget {
  final List<Map<String, dynamic>> markets;
  final void Function(int marketId, String session) onApply;

  const SingleAnkFilterCard({
    super.key,
    required this.markets,
    required this.onApply,
  });

  @override
  State<SingleAnkFilterCard> createState() => _SingleAnkFilterCardState();
}

class _SingleAnkFilterCardState extends State<SingleAnkFilterCard> {
  int _selectedMarketId = 0;
  String _selectedSession = 'open';

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().toIso8601String().split('T').first;
    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total Bids On Single Ank Of Date $today',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textDark),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 260,
                child: _buildField(
                  'Game Name',
                  DropdownButtonFormField<int>(
                    initialValue: _selectedMarketId,
                    isExpanded: true,
                    decoration: _inputDecoration(),
                    items: [
                      const DropdownMenuItem(value: 0, child: Text('All Markets', style: TextStyle(fontSize: 13))),
                      ...widget.markets.map(
                        (m) => DropdownMenuItem(
                          value: int.tryParse('${m['id']}') ?? 0,
                          child: Text('${m['name']}', style: const TextStyle(fontSize: 13)),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _selectedMarketId = v ?? 0),
                  ),
                ),
              ),
              SizedBox(
                width: 200,
                child: _buildField(
                  'Market Time',
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSession,
                    isExpanded: true,
                    decoration: _inputDecoration(),
                    items: const [
                      DropdownMenuItem(value: 'open', child: Text('Open Market', style: TextStyle(fontSize: 13))),
                      DropdownMenuItem(value: 'close', child: Text('Close Market', style: TextStyle(fontSize: 13))),
                    ],
                    onChanged: (v) => setState(() => _selectedSession = v ?? 'open'),
                  ),
                ),
              ),
              SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: () => widget.onApply(_selectedMarketId, _selectedSession),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  child: const Text('Get', style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildField(String label, Widget child) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          child,
        ],
      );

  InputDecoration _inputDecoration() => InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFFCED4DA)),
        ),
      );
}

class GameReportFilterCard extends StatefulWidget {
  final List<Map<String, dynamic>> markets;
  final void Function(String date, int marketId) onApply;

  const GameReportFilterCard({
    super.key,
    required this.markets,
    required this.onApply,
  });

  @override
  State<GameReportFilterCard> createState() => _GameReportFilterCardState();
}

class _GameReportFilterCardState extends State<GameReportFilterCard> {
  final _dateController = TextEditingController(
    text: DateTime.now().toIso8601String().split('T').first,
  );
  int _selectedMarketId = 0;

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Game Report',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textDark),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 200,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Date (YYYY-MM-DD)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _dateController,
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 250,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Game Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int>(
                      initialValue: _selectedMarketId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                      items: [
                        const DropdownMenuItem(value: 0, child: Text('All', style: TextStyle(fontSize: 13))),
                        ...widget.markets.map(
                          (m) => DropdownMenuItem(
                            value: int.tryParse('${m['id']}') ?? 0,
                            child: Text('${m['name']}', style: const TextStyle(fontSize: 13)),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _selectedMarketId = v ?? 0),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: () => widget.onApply(_dateController.text.trim(), _selectedMarketId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  child: const Text('Get Report', style: TextStyle(fontSize: 13)),
                ),
              ),
              SizedBox(
                height: 38,
                child: ElevatedButton(
                  onPressed: () {
                    final today = DateTime.now().toIso8601String().split('T').first;
                    setState(() {
                      _dateController.text = today;
                      _selectedMarketId = 0;
                    });
                    widget.onApply(today, 0);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  child: const Text('CLEAR', style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class FinancialSummaryAndHistoryCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> recentDeposits;
  final void Function(String menuTitle, {String? date, String? status, String? mode}) onNavigate;
  final void Function(int userId)? onUserTap;
  final String selectedDate;

  const FinancialSummaryAndHistoryCard({
    super.key,
    required this.summary,
    required this.recentDeposits,
    required this.onNavigate,
    this.onUserTap,
    this.selectedDate = '',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 750;
              final leftColumn = _buildLeftSummaryColumn();
              final rightColumn = _buildRightSummaryColumn();
              if (isNarrow) {
                return Column(
                  children: [
                    leftColumn,
                    const SizedBox(height: 12),
                    rightColumn,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: leftColumn),
                  const SizedBox(width: 16),
                  Expanded(child: rightColumn),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          const Text(
            'Fund Request Auto Deposit History',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textDark),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 750),
              child: Table(
                border: TableBorder.all(color: AppColors.borderLight, width: 1),
                columnWidths: const {
                  0: FixedColumnWidth(60),
                  1: FlexColumnWidth(2),
                  2: FlexColumnWidth(2),
                  3: FlexColumnWidth(1.2),
                  4: FlexColumnWidth(2),
                  5: FlexColumnWidth(1.2),
                },
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
                    children: [
                      _th('#'),
                      _th('User Name'),
                      _th('Mobile'),
                      _th('Amount'),
                      _th('Date'),
                      _th('Status'),
                    ],
                  ),
                  if (recentDeposits.isEmpty)
                    TableRow(
                      children: [
                        _td(const Text('-')),
                        _td(const Text('No deposits yet', style: TextStyle(color: AppColors.textMuted))),
                        _td(const Text('-')),
                        _td(const Text('-')),
                        _td(const Text('-')),
                        _td(const Text('-')),
                      ],
                    )
                  else
                    ...recentDeposits.map((row) {
                      final status = '${row['status'] ?? 'pending'}';
                      final statusColor = status == 'approved'
                          ? AppColors.success
                          : status == 'rejected'
                              ? AppColors.danger
                              : AppColors.primary;
                      final userId = int.tryParse('${row['user_id'] ?? 0}') ?? 0;
                      final mobile = '${row['mobile'] ?? ''}';
                      return TableRow(
                        children: [
                          _td(Text('${row['id']}', style: const TextStyle(fontSize: 13))),
                          _td(MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: InkWell(
                              onTap: (userId > 0 && onUserTap != null) ? () => onUserTap!(userId) : null,
                              child: Text(
                                '${row['user_name'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w500,
                                ),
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
                          _td(Text('₹${row['amount'] ?? 0}', style: const TextStyle(fontSize: 13))),
                          _td(Text('${row['created_at'] ?? ''}', style: const TextStyle(fontSize: 13))),
                          _td(
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: statusColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                status,
                                style: const TextStyle(fontSize: 11.5, color: Colors.white, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ),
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

  Widget _buildLeftSummaryColumn() {
    final d = selectedDate.isNotEmpty ? selectedDate : null;
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.tableBorder, width: 1)),
      child: Column(
        children: [
          _summaryRow('Total Bid Amount', '${summary['total_bid_amount'] ?? 0} ₹',
              onView: () => onNavigate('User Bid History', date: d)),
          const Divider(height: 1, color: AppColors.tableBorder),
          _summaryRow('Total Winning Amount', '${summary['total_winning_amount'] ?? 0} ₹',
              onView: () => onNavigate('Winning Report', date: d)),
          const Divider(height: 1, color: AppColors.tableBorder),
          Container(
            color: AppColors.profitGreen,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total Profit Amount',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                ),
                Text(
                  '${summary['total_profit_amount'] ?? 0} ₹',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRightSummaryColumn() {
    final d = selectedDate.isNotEmpty ? selectedDate : null;
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.tableBorder, width: 1)),
      child: Column(
        children: [
          _summaryRow('Withdraw Request', '${summary['withdraw_request_pending'] ?? 0} ₹',
              onView: () => onNavigate('Withdraw Request', status: 'pending')),
          const Divider(height: 1, color: AppColors.tableBorder),
          _summaryRow('Total Deposit ( UPI )', '${summary['total_deposit_upi'] ?? 0} ₹',
              onView: () => onNavigate('Auto Deposit History', date: d, mode: 'auto')),
          const Divider(height: 1, color: AppColors.tableBorder),
          _summaryRow('Add Funds ( Manually )', '${summary['add_funds_manual'] ?? 0} ₹',
              onView: () => onNavigate('Fund Request', date: d, mode: 'manual')),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, {VoidCallback? onView}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
          ),
          Expanded(
            flex: 2,
            child: Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
          ),
          if (onView != null)
            SizedBox(
              height: 28,
              child: ElevatedButton(
                onPressed: onView,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('View', style: TextStyle(fontSize: 12)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _th(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      );

  Widget _td(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Align(alignment: Alignment.centerLeft, child: child),
      );
}
