import 'package:flutter/material.dart';

import '../data/matka_numbers.dart';
import '../services/admin_api.dart';
import '../widgets/skote_kit.dart';

class WinningPredictionScreen extends StatefulWidget {
  /// 'main', 'starline' or 'gali' games. Galidesawar predicts a Jodi instead of a session's panna.
  final String category;
  const WinningPredictionScreen({super.key, this.category = 'main'});

  @override
  State<WinningPredictionScreen> createState() => _WinningPredictionScreenState();
}

class _WinningPredictionScreenState extends State<WinningPredictionScreen> {
  String _date = isoToday();

  List<Map<String, dynamic>> _markets = [];
  int _selectedMarketId = 0;
  String _selectedSession = ''; // Default: Select Session
  String? _openPanna;
  String? _closePanna;
  String? _jodi;
  bool _loading = false;
  bool _showOutput = false;
  double _totalBid = 0;
  double _totalWin = 0;
  List<Map<String, dynamic>> _items = [];

  late final List<String> _allPanas = MatkaNumbers.allPanas;

  @override
  void initState() {
    super.initState();
    _loadMarkets();
  }

  Future<void> _loadMarkets() async {
    try {
      final res = await AdminApi.instance.get('/admin/markets', query: {'category': widget.category});
      if (res is List && mounted) {
        setState(() {
          _markets = res.cast<Map<String, dynamic>>();
        });
      }
    } catch (_) {}
  }

  Future<void> _predict() async {
    if (_selectedMarketId <= 0) {
      _toast('Please select a game.');
      return;
    }
    if (_gali) {
      if (_jodi == null) return _toast('Please select Jodi from dropdown.');
      return _load({'jodi': _jodi!});
    }
    if (_selectedSession.isEmpty) {
      _toast('Please select a session (Open or Close).');
      return;
    }
    if (_openPanna == null || _openPanna!.length != 3) {
      _toast('Please select Open Panna from dropdown.');
      return;
    }
    if (_selectedSession == 'close' && (_closePanna == null || _closePanna!.length != 3)) {
      _toast('Please select Close Panna from dropdown.');
      return;
    }
    await _load({
      'session': _selectedSession,
      'open_panna': _openPanna!,
      if (_selectedSession == 'close' && _closePanna != null) 'close_panna': _closePanna!,
    });
  }

  Future<void> _load(Map<String, String> result) async {
    setState(() => _loading = true);
    try {
      final data = await AdminApi.instance.get('/admin/reports/winning-prediction', query: {
        'date': _date,
        'market_id': '$_selectedMarketId',
        ...result,
      });
      if (data is Map && mounted) {
        setState(() {
          _showOutput = true;
          _totalBid = double.tryParse('${data['total_bid_amount'] ?? 0}') ?? 0;
          _totalWin = double.tryParse('${data['total_winning_amount'] ?? 0}') ?? 0;
          _items = ((data['items'] as List?) ?? []).cast<Map<String, dynamic>>();
        });
      }
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _gali => widget.category == 'gali';

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final pannas = [for (final p in _allPanas) (p, p)];
    return Column(
      children: [
        SkCard.filter(
          title: 'Select Game',
          bottom: 36,
          child: SkGrid(cols: [
            SkCol(2, SkField('Result Date', SkDate(value: _date, onChanged: (v) => setState(() => _date = v)))),
            SkCol(
              2,
              SkField(
                'Game Name',
                SkSelect<int>(
                  value: _selectedMarketId,
                  hint: '-Select Game Name-',
                  items: marketOptions(_markets),
                  onChanged: (v) => setState(() => _selectedMarketId = v ?? 0),
                ),
              ),
            ),
            if (_gali)
              SkCol(
                2,
                SkField(
                  'Jodi',
                  SkSelect<String>(
                    value: _jodi,
                    hint: 'Jodi',
                    items: [
                      for (var i = 0; i < 100; i++) ('$i'.padLeft(2, '0'), '$i'.padLeft(2, '0')),
                    ],
                    onChanged: (v) => setState(() => _jodi = v),
                  ),
                ),
              )
            else
              SkCol(
                2,
                SkField(
                  'Session',
                  SkSelect<String>(
                    value: _selectedSession,
                    items: const [('', 'Session'), ('open', 'Open'), ('close', 'Close')],
                    onChanged: (v) => setState(() {
                      _selectedSession = v ?? '';
                      _showOutput = false;
                      if (_selectedSession != 'close') _closePanna = null;
                    }),
                  ),
                ),
              ),
            if (_selectedSession.isNotEmpty)
              SkCol(
                2,
                SkField(
                  'Open Panna',
                  SkSelect<String>(
                    value: _openPanna,
                    hint: 'Select Pana',
                    items: pannas,
                    onChanged: (v) => setState(() => _openPanna = v),
                  ),
                ),
              ),
            if (_selectedSession == 'close')
              SkCol(
                2,
                SkField(
                  'Close Panna',
                  SkSelect<String>(
                    value: _closePanna,
                    hint: 'Select Pana',
                    items: pannas,
                    onChanged: (v) => setState(() => _closePanna = v),
                  ),
                ),
              ),
            SkCol(2, SkButton(_loading ? '...' : 'Go', block: true, onPressed: _loading ? null : _predict)),
          ]),
        ),
        if (_showOutput) ...[
          const SizedBox(height: kGap),
          SkCard(
            title: 'Winning Prediction List',
            titleGap: 16.5,
            bottom: 36,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 32,
                  runSpacing: 6,
                  children: [
                    Text('Total Bid Amount : ${fmtNum(_totalBid)} ₹',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    Text('Total Winning Amount : ${fmtNum(_totalWin)} ₹',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 16),
                SkTable(
                  minWidth: 1000,
                  headers: const [
                    '#',
                    'Date',
                    'User',
                    'Mobile',
                    'Game Type',
                    'Session',
                    'Open Panna',
                    'Open Digit',
                    'Close Digit',
                    'Close Panna',
                    'Bid Amount',
                    'Won Amount',
                  ],
                  rows: [
                    for (final (i, w) in _items.indexed)
                      [
                        '${i + 1}',
                        fmtDay(w['date']),
                        '${w['user_name']}',
                        SkMobile('${w['mobile'] ?? ''}'),
                        fmtMode(w['mode_key']),
                        w['session'] == 'full' ? '' : fmtMode(w['session']),
                        '${w['open_panna']}',
                        '${w['open_digit']}',
                        '${w['close_digit']}',
                        '${w['close_panna']}',
                        fmtNum(w['points']),
                        fmtNum(w['won_amount']),
                      ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
