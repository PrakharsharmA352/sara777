import 'package:flutter/material.dart';

import '../data/matka_numbers.dart';
import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

/// Points sold per number (jantri), totalled from the bid report.
class CustomerSellReportScreen extends StatefulWidget {
  const CustomerSellReportScreen({super.key});

  @override
  State<CustomerSellReportScreen> createState() => _CustomerSellReportScreenState();
}

class _CustomerSellReportScreenState extends State<CustomerSellReportScreen> {
  /// `/admin/reports/bids` returns at most this many rows per call.
  static const _apiRowLimit = 300;

  String _date = isoToday();
  int _marketId = 0;
  String _session = 'open';
  List<Map<String, dynamic>> _markets = [];
  Map<String, double> _points = {};
  bool _loading = true;
  bool _incomplete = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = AdminApi.instance;
      if (_markets.isEmpty) {
        _markets = ((await api.get('/admin/markets') as List?) ?? []).cast<Map<String, dynamic>>();
      }
      // Jodi bids are stored under session "full", so they are fetched alongside the chosen session.
      final batches = await Future.wait([
        for (final session in [_session, 'full'])
          api.get('/admin/reports/bids', query: {
            'date': _date,
            'session': session,
            if (_marketId > 0) 'market_id': '$_marketId',
          }),
      ]);
      final totals = <String, double>{};
      var incomplete = false;
      for (final batch in batches) {
        final rows = ((batch as List?) ?? []).cast<Map<String, dynamic>>();
        if (rows.length >= _apiRowLimit) incomplete = true;
        for (final b in rows) {
          if (b['status'] == 'reverted') continue;
          final number = '${b['number_val'] ?? ''}'.trim();
          totals[number] = (totals[number] ?? 0) + (double.tryParse('${b['points'] ?? 0}') ?? 0);
        }
      }
      _points = totals;
      _incomplete = incomplete;
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clear() {
    _date = isoToday();
    _marketId = 0;
    _session = 'open';
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final jodi = MatkaNumbers.jodiDigits;
    const digits = MatkaNumbers.singleDigits;
    return Column(
      children: [
        SkCard.filter(
          title: 'Customer Sell Report',
          child: SkGrid(cols: [
            SkCol(2, SkField('Date', SkDate(value: _date, onChanged: (v) => setState(() => _date = v)))),
            SkCol(
              2,
              SkField(
                'Game Name',
                SkSelect<int>(
                  value: _marketId,
                  items: marketOptions(_markets, all: 'All Games'),
                  onChanged: (v) => setState(() => _marketId = v ?? 0),
                ),
              ),
            ),
            SkCol(
              2,
              SkField(
                'Session',
                SkSelect<String>(
                  value: _session,
                  items: const [('open', 'Open'), ('close', 'Close')],
                  onChanged: (v) => setState(() => _session = v ?? 'open'),
                ),
              ),
            ),
            SkCol(2, SkButton('Submit', block: true, onPressed: _loading ? null : _load)),
            SkCol(2, SkButton('CLEAR', block: true, color: AppColors.danger, onPressed: _loading ? null : _clear)),
          ]),
        ),
        const SizedBox(height: kGap),
        if (_loading)
          const SkLoadingCard()
        else ...[
          if (_incomplete) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(color: const Color(0xFFFCF0DB), borderRadius: BorderRadius.circular(4)),
              child: const Text(
                'Only the latest $_apiRowLimit bids are counted, so these totals are incomplete. '
                'Choose a single game to narrow the report.',
                style: TextStyle(fontSize: 13, color: Color(0xFF916C2E)),
              ),
            ),
            const SizedBox(height: kGap),
          ],
          _section('Jodi', [...jodi.skip(1), jodi.first]),
          _section('Single Digit', [...digits.skip(1), digits.first]),
          _section('Single Panna', MatkaNumbers.singlePanas),
          _section('Double Panna', MatkaNumbers.doublePanas),
          _section('Triple Panna', MatkaNumbers.triplePanas, last: true),
        ],
      ],
    );
  }

  Widget _section(String title, List<String> numbers, {bool last = false}) {
    // Twelve cells a row; the first row gives two of them to the Digit/Point captions.
    final phone = isPhone(context);
    final cells = phone ? 1 : 12;
    final strips = <Widget>[if (phone) _strip(const [], 2, true)];
    for (var i = 0; i < numbers.length;) {
      final head = i == 0 && !phone;
      final take = head ? cells - 2 : cells;
      strips.add(_strip(numbers.skip(i).take(take).toList(), cells, head));
      i += take;
    }
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: last ? 0 : kGap),
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(left: 12, bottom: 7), child: SkCardTitle(title)),
          ...strips,
        ],
      ),
    );
  }

  Widget _strip(List<String> numbers, int cells, bool head) {
    const line = BorderSide();
    const bold = TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w700);
    Widget cell(Widget child) => SizedBox(height: 29.8, child: Center(child: child));
    final used = numbers.length + (head ? 2 : 0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: FractionallySizedBox(
        widthFactor: used / cells,
        alignment: Alignment.centerLeft,
        child: Table(
          border: TableBorder(
            top: line,
            bottom: line,
            right: line,
            left: head ? line : BorderSide.none,
            horizontalInside: line,
            verticalInside: line,
          ),
          columnWidths: head ? const {0: FlexColumnWidth(2)} : null,
          children: [
            TableRow(children: [
              if (head) cell(const Text('Digit', style: bold)),
              for (final n in numbers) cell(Text(n, style: bold)),
            ]),
            TableRow(children: [
              if (head) cell(const Text('Point', style: bold)),
              for (final n in numbers)
                cell(Container(
                  height: 17,
                  constraints: const BoxConstraints(minWidth: 16.5),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: (_points[n] ?? 0) > 0 ? AppColors.success : AppColors.danger,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      fmtNum(_points[n] ?? 0),
                      maxLines: 1,
                      style:
                          const TextStyle(fontSize: 11, height: 1.2, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
                )),
            ]),
          ],
        ),
      ),
    );
  }
}
