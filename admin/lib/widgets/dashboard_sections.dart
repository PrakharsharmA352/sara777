import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'skote_kit.dart';

class SingleAnkFilterCard extends StatefulWidget {
  /// The day chosen in Game Report.
  final String date;
  final List<Map<String, dynamic>> markets;
  final void Function(int marketId, String session) onApply;

  const SingleAnkFilterCard({
    super.key,
    required this.date,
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
    return SkCard.filter(
      titleGap: 24,
      bottom: 36,
      title: 'Total Bids On Single Ank Of Date ${fmtDay(widget.date)}',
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
    return SkCard.filter(
      titleGap: 24,
      bottom: 36,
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
    return Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 24),
      child: Column(
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _buildGameSummary()),
            Expanded(child: _buildWalletSummary()),
          ]),
          const SizedBox(height: 20),
          SkCard(
            inset: 4,
            title: 'Fund Request Auto Deposit History',
            titleGap: 16.5,
            bottom: 36,
            child: SkTable(
              headers: const ['#', 'User Name', 'Mobile', 'Amount', 'Date', 'Status'],
              empty: 'No deposits on this date',
              rows: [
                for (final (i, r) in recentDeposits.indexed)
                  [
                    '${i + 1}',
                    SkLink('${r['user_name'] ?? ''}', onTap: _userTap(r)),
                    SkMobile('${r['mobile'] ?? ''}'),
                    fmtNum(r['amount']),
                    fmtDateTime(r['created_at']),
                    SkBadge.request(r['status'] ?? 'pending', darkText: true),
                  ],
              ],
            ),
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
        _row('Total Bid Amount', summary['total_bid_amount'], onView: () => onNavigate('User Bid History', date: _day)),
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
            onView: () => onNavigate('Add Fund Report', date: _day, mode: 'manual')),
      ]);

  Widget _row(String label, Object? value, {VoidCallback? onView, bool highlight = false}) {
    // A loss must not be painted in the green profit colour.
    final loss = highlight && (num.tryParse('${value ?? 0}') ?? 0) < 0;
    final style = TextStyle(
      fontSize: 13,
      height: 1.5,
      fontWeight: highlight ? FontWeight.w500 : FontWeight.w400,
      color: highlight ? Colors.white : AppColors.textDark,
    );
    final box = BoxDecoration(
      color: highlight ? (loss ? AppColors.danger : AppColors.profitGreen) : Colors.white,
      border: Border.all(color: highlight ? Colors.transparent : AppColors.tableBorder),
    );
    return LayoutBuilder(builder: (context, c) {
      if (isPhone(context)) {
        // Half the screen each: the label beside the amount, with View under it.
        return Container(
          constraints: const BoxConstraints(minHeight: 80),
          padding: const EdgeInsets.fromLTRB(12, 9.5, 10, 9.5),
          decoration: box,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(label, style: style)),
              const SizedBox(width: 6),
              SizedBox(
                width: 56,
                child: Column(children: [
                  Text('${fmtNum(value)} ₹', textAlign: TextAlign.center, style: style),
                  if (onView != null) SkButton('View', size: SkSize.small, block: true, onPressed: onView),
                ]),
              ),
            ],
          ),
        );
      }
      return Container(
        height: 48.4,
        padding: EdgeInsets.only(left: highlight ? 25 : 22, right: 22),
        decoration: box,
        child: Row(
          crossAxisAlignment: highlight ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: (c.maxWidth - 22) * (highlight ? 0.494 : 7 / 12),
              child: Padding(padding: EdgeInsets.only(top: highlight ? 0 : 9.5), child: Text(label, style: style)),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: highlight ? 0 : 9.5),
                child: Text('${fmtNum(value)} ₹', style: style),
              ),
            ),
            if (onView != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: SizedBox(width: 54, child: SkButton('View', size: SkSize.small, block: true, onPressed: onView)),
              ),
          ],
        ),
      );
    });
  }
}
