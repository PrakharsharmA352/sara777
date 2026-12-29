import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'skote_kit.dart';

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
  int _marketId = 0;
  String _session = 'open';

  @override
  Widget build(BuildContext context) {
    return SkCard(
      title: 'Total Bids On Single Ank Of Date ${fmtDay(isoToday())}',
      child: SkGrid(cols: [
        SkCol(
          5,
          SkField(
            'Game Name',
            SkSelect<int>(
              value: _marketId,
              items: marketOptions(widget.markets, all: 'All Markets'),
              onChanged: (v) => setState(() => _marketId = v ?? 0),
            ),
          ),
        ),
        SkCol(
          5,
          SkField(
            'Market Time',
            SkSelect<String>(
              value: _session,
              items: const [('open', 'Open Market'), ('close', 'Close Market')],
              onChanged: (v) => setState(() => _session = v ?? 'open'),
            ),
          ),
        ),
        SkCol(2, SkButton('Get', block: true, onPressed: () => widget.onApply(_marketId, _session))),
      ]),
    );
  }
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
  String _date = isoToday();
  int _marketId = 0;

  @override
  Widget build(BuildContext context) {
    return SkCard(
      title: 'Game Report',
      child: SkGrid(cols: [
        SkCol(4, SkField('Date', SkDate(value: _date, onChanged: (v) => setState(() => _date = v)))),
        SkCol(
          4,
          SkField(
            'Game Name',
            SkSelect<int>(
              value: _marketId,
              items: marketOptions(widget.markets, all: 'All'),
              onChanged: (v) => setState(() => _marketId = v ?? 0),
            ),
          ),
        ),
        SkCol(2, SkButton('Get Report', block: true, onPressed: () => widget.onApply(_date, _marketId))),
        SkCol(
          2,
          SkButton(
            'CLEAR',
            block: true,
            color: AppColors.danger,
            onPressed: () {
              setState(() {
                _date = isoToday();
                _marketId = 0;
              });
              widget.onApply(_date, 0);
            },
          ),
        ),
      ]),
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
    return SkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, c) => c.maxWidth < 640
                ? Column(children: [_buildGameSummary(), const SizedBox(height: 12), _buildWalletSummary()])
                : Row(children: [
                    Expanded(child: _buildGameSummary()),
                    Expanded(child: _buildWalletSummary()),
                  ]),
          ),
          const SizedBox(height: 32),
          const SkCardTitle('Fund Request Auto Deposit History'),
          const SizedBox(height: 12),
          SkTable(
            headers: const ['#', 'User Name', 'Mobile', 'Amount', 'Date', 'Status'],
            minWidth: 620,
            empty: 'No deposits yet',
            rows: [
              for (final (i, r) in recentDeposits.indexed)
                [
                  '${i + 1}',
                  SkLink('${r['user_name'] ?? ''}', onTap: _userTap(r)),
                  SkMobile('${r['mobile'] ?? ''}'),
                  fmtNum(r['amount']),
                  fmtDateTime(r['created_at']),
                  SkBadge.request(r['status'] ?? 'pending'),
                ],
            ],
          ),
        ],
      ),
    );
  }

  VoidCallback? _userTap(Map<String, dynamic> row) {
    final id = int.tryParse('${row['user_id'] ?? 0}') ?? 0;
    return id > 0 && onUserTap != null ? () => onUserTap!(id) : null;
  }

  String? get _day => selectedDate.isEmpty ? null : selectedDate;

  Widget _buildGameSummary() => Column(children: [
        _row('Total Bid Amount', summary['total_bid_amount'],
            onView: () => onNavigate('User Bid History', date: _day)),
        _row('Total Winning Amount', summary['total_winning_amount'],
            onView: () => onNavigate('Winning Report', date: _day)),
        _row('Total Profit Amount', summary['total_profit_amount'], highlight: true),
      ]);

  Widget _buildWalletSummary() => Column(children: [
        _row('Withdraw Request', summary['withdraw_request_pending'],
            onView: () => onNavigate('Withdraw Request', status: 'pending')),
        _row('Total Deposit ( UPI )', summary['total_deposit_upi'],
            onView: () => onNavigate('Auto Deposit History', date: _day, mode: 'auto')),
        _row('Add Funds ( Manually )', summary['add_funds_manual'],
            onView: () => onNavigate('Fund Request', date: _day, mode: 'manual')),
      ]);

  Widget _row(String label, Object? value, {VoidCallback? onView, bool highlight = false}) {
    // A loss must not be painted in the green profit colour.
    final loss = highlight && (num.tryParse('${value ?? 0}') ?? 0) < 0;
    final style = TextStyle(fontSize: 13, color: highlight ? Colors.white : AppColors.textDark);
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: highlight ? (loss ? AppColors.danger : AppColors.profitGreen) : Colors.white,
        border: Border.all(color: highlight ? Colors.transparent : AppColors.tableBorder),
      ),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text(label, style: style)),
          Expanded(flex: 3, child: Text('${fmtNum(value)} ₹', style: style)),
          SizedBox(
            width: 56,
            child: onView == null ? null : SkButton('View', small: true, onPressed: onView),
          ),
        ],
      ),
    );
  }
}
