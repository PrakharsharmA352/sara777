import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_cards.dart';

class WinningPredictionScreen extends StatefulWidget {
  final String title;
  const WinningPredictionScreen({super.key, this.title = 'WINNING PREDICTION'});

  @override
  State<WinningPredictionScreen> createState() => _WinningPredictionScreenState();
}

class _WinningPredictionScreenState extends State<WinningPredictionScreen> {
  final _dateCtrl = TextEditingController(text: DateTime.now().toIso8601String().split('T').first);
  final _openPannaCtrl = TextEditingController();
  final _closePannaCtrl = TextEditingController();

  List<Map<String, dynamic>> _markets = [];
  int _selectedMarketId = 0;
  String _selectedSession = 'open';
  bool _loading = false;
  bool _showOutput = false;
  double _totalBid = 0;
  double _totalWin = 0;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _loadMarkets();
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _openPannaCtrl.dispose();
    _closePannaCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMarkets() async {
    try {
      final res = await AdminApi.instance.get('/admin/markets');
      if (res is List && mounted) {
        setState(() {
          _markets = res.cast<Map<String, dynamic>>();
          if (_markets.isNotEmpty) {
            _selectedMarketId = int.tryParse('${_markets.first['id']}') ?? 0;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _predict() async {
    if (_selectedMarketId <= 0 || _openPannaCtrl.text.trim().length != 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select market and enter 3-digit Open Panna')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final data = await AdminApi.instance.get('/admin/reports/winning-prediction', query: {
        'date': _dateCtrl.text.trim(),
        'market_id': '$_selectedMarketId',
        'session': _selectedSession,
        'open_panna': _openPannaCtrl.text.trim(),
        if (_selectedSession == 'close' && _closePannaCtrl.text.trim().isNotEmpty)
          'close_panna': _closePannaCtrl.text.trim(),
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const Text('Dashboards  /  Winning Prediction', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          decoration: skoteCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Game', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  _field(
                    'Result Date',
                    SizedBox(
                      width: 170,
                      child: TextField(controller: _dateCtrl, style: const TextStyle(fontSize: 13), decoration: _dec()),
                    ),
                  ),
                  _field(
                    'Game Name',
                    SizedBox(
                      width: 220,
                      child: DropdownButtonFormField<int>(
                        initialValue: _selectedMarketId > 0 ? _selectedMarketId : null,
                        isExpanded: true,
                        decoration: _dec(),
                        items: _markets
                            .map((m) => DropdownMenuItem(
                                  value: int.tryParse('${m['id']}') ?? 0,
                                  child: Text('${m['name']}', style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedMarketId = v ?? 0),
                      ),
                    ),
                  ),
                  _field(
                    'Session',
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedSession,
                        decoration: _dec(),
                        items: const [
                          DropdownMenuItem(value: 'open', child: Text('Open', style: TextStyle(fontSize: 13))),
                          DropdownMenuItem(value: 'close', child: Text('Close', style: TextStyle(fontSize: 13))),
                        ],
                        onChanged: (v) => setState(() => _selectedSession = v ?? 'open'),
                      ),
                    ),
                  ),
                  _field(
                    'Open Panna',
                    SizedBox(
                      width: 140,
                      child: TextField(
                        controller: _openPannaCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 3,
                        style: const TextStyle(fontSize: 13),
                        decoration: _dec().copyWith(hintText: 'e.g. 124', counterText: ''),
                      ),
                    ),
                  ),
                  if (_selectedSession == 'close')
                    _field(
                      'Close Panna',
                      SizedBox(
                        width: 140,
                        child: TextField(
                          controller: _closePannaCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 3,
                          style: const TextStyle(fontSize: 13),
                          decoration: _dec().copyWith(hintText: 'e.g. 389', counterText: ''),
                        ),
                      ),
                    ),
                  SizedBox(
                    height: 38,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _predict,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                      child: Text(_loading ? '...' : 'Go', style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
              if (_showOutput) ...[
                const SizedBox(height: 24),
                Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  children: [
                    _pillBox(Icons.gavel, 'Total Bid Amount : ₹$_totalBid'),
                    _pillBox(Icons.account_balance_wallet_outlined, 'Total Winning Amount : ₹$_totalWin'),
                  ],
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 950),
                    child: Table(
                      border: TableBorder.all(color: AppColors.borderLight, width: 1),
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(color: Color(0xFFF8F9FA)),
                          children: [
                            _th('#'),
                            _th('Date'),
                            _th('User'),
                            _th('Mobile'),
                            _th('Game Type'),
                            _th('Session'),
                            _th('Open Panna'),
                            _th('Open Digit'),
                            _th('Close Digit'),
                            _th('Close Panna'),
                            _th('Bid Amount'),
                            _th('Won Amount'),
                          ],
                        ),
                        ..._items.map((w) => TableRow(
                              children: [
                                _td('${w['bid_id']}'),
                                _td('${w['date']}'),
                                _td('${w['user_name']}'),
                                _td('${w['mobile']}'),
                                _td('${w['mode_key']}'),
                                _td('${w['session']}'),
                                _td('${w['open_panna']}'),
                                _td('${w['open_digit']}'),
                                _td('${w['close_digit']}'),
                                _td('${w['close_panna']}'),
                                _td('₹${w['points']}'),
                                _td('₹${w['won_amount']}'),
                              ],
                            )),
                      ],
                    ),
                  ),
                ),
                if (_items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: Text('No matching winning records found', style: TextStyle(color: AppColors.textMuted))),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _pillBox(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF3F3F9),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(width: 8),
            Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _field(String label, Widget child) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          child,
        ],
      );

  InputDecoration _dec() => InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
      );

  Widget _th(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Text(text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
      );

  Widget _td(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Text(text, style: const TextStyle(fontSize: 12.5)),
      );
}
