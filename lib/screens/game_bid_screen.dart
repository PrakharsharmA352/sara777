import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';

enum GameBidKind { standard, bulk, spdptp, sangam }

class _BidEntry {
  final String number;
  final int points;
  final String type;
  const _BidEntry({required this.number, required this.points, required this.type});
}

/// Interactive Game Bidding screen wired to POST /api/v1/bids.
class GameBidScreen extends StatefulWidget {
  const GameBidScreen({super.key});

  @override
  State<GameBidScreen> createState() => _GameBidScreenState();
}

class _GameBidScreenState extends State<GameBidScreen> {
  final _digitCtrl = TextEditingController();
  final _extraDigitCtrl = TextEditingController();
  final _pointsCtrl = TextEditingController();

  String _session = 'OPEN';
  bool _sp = true;
  bool _dp = false;
  bool _tp = false;
  bool _submitting = false;
  final List<_BidEntry> _bids = [];

  late final int _marketId;
  late final String _market;
  late final String _modeKey;
  late final GameBidKind _kind;
  late final bool _openSessionOpen;
  late final bool _closeSessionOpen;

  /// 'main', 'starline' or 'gali'. The last two have one result, so there is no session to choose.
  late final String _category;
  late final DateTime _drawDate;

  bool get _side => _category != 'main';

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is Map) {
      _marketId = (args['marketId'] as int?) ?? 0;
      _market = (args['market'] as String?) ?? 'Market';
      _modeKey = (args['modeKey'] as String?) ?? 'single_digits';
      _kind = (args['kind'] as GameBidKind?) ?? GameBidKind.standard;
      _openSessionOpen = args['openSessionOpen'] != false;
      _closeSessionOpen = args['closeSessionOpen'] != false;
      _category = (args['category'] as String?) ?? 'main';
      _drawDate = (_side ? DateTime.tryParse('${args['drawDate']}') : null) ?? DateTime.now();
    } else {
      _marketId = 0;
      _market = 'Market';
      _modeKey = 'single_digits';
      _kind = GameBidKind.standard;
      _openSessionOpen = true;
      _closeSessionOpen = true;
      _category = 'main';
      _drawDate = DateTime.now();
    }
    if (_side) Get.find<AppSession>().fetchSideRates(_category);
    if (!_openSessionOpen && _closeSessionOpen) {
      _session = 'CLOSE';
    }
  }

  @override
  void dispose() {
    _digitCtrl.dispose();
    _extraDigitCtrl.dispose();
    _pointsCtrl.dispose();
    super.dispose();
  }

  String get _todayFormatted {
    final now = _drawDate;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${now.day.toString().padLeft(2, '0')}-${months[now.month - 1]}-${now.year}';
  }

  int get _totalPoints => _bids.fold(0, (s, b) => s + b.points);

  void _error(String msg) =>
      Get.snackbar('error'.tr, msg, snackPosition: SnackPosition.BOTTOM);

  static String _minBidText(int points) => points == 10 ? 'min_bid_points'.tr : '${'min_bid_is'.tr}: $points';

  int get _sideDigits => switch (_modeKey) {
        'single_pana' || 'double_pana' || 'triple_paana' => 3,
        'jodi' => 2,
        _ => 1,
      };

  /// The server checks this too; here it saves the player a failed submit.
  bool _validSideNumber(String number) {
    if (number.length != _sideDigits) return false;
    final distinct = number.split('').toSet().length;
    return switch (_modeKey) {
      'single_pana' => distinct == 3,
      'double_pana' => distinct == 2,
      'triple_paana' => distinct == 1,
      _ => true,
    };
  }

  void _addStandardBid() {
    final session = Get.find<AppSession>();
    final minPts = session.minBidFor(_modeKey, category: _category);
    final numText = _digitCtrl.text.trim();
    final pts = int.tryParse(_pointsCtrl.text.trim()) ?? 0;
    if (numText.isEmpty || (_side && !_validSideNumber(numText))) return _error('enter_valid_digit'.tr);
    if (_kind == GameBidKind.sangam && _extraDigitCtrl.text.trim().isEmpty) {
      return _error('enter_valid_digit'.tr);
    }
    if (pts < minPts) return _error(_minBidText(minPts));

    final number = _kind == GameBidKind.sangam
        ? '$numText-${_extraDigitCtrl.text.trim()}'
        : numText;

    String typeLabel = _side ? _modeKey.tr : _session;
    if (_kind == GameBidKind.spdptp) {
      final tags = [if (_sp) 'SP', if (_dp) 'DP', if (_tp) 'TP'];
      if (tags.isEmpty) return _error('select_spdptp'.tr);
      typeLabel = '$_session (${tags.join('/')})';
    }

    setState(() {
      _bids.add(_BidEntry(number: number, points: pts, type: typeLabel));
      _digitCtrl.clear();
      _extraDigitCtrl.clear();
      _pointsCtrl.clear();
    });
  }

  void _onBulkDigitTap(int digit) {
    final minPts = Get.find<AppSession>().minBidFor(_modeKey, category: _category);
    final pts = int.tryParse(_pointsCtrl.text.trim()) ?? 0;
    if (pts < minPts) return _error(_minBidText(minPts));
    setState(() {
      _bids.add(_BidEntry(number: '$digit', points: pts, type: _session));
    });
  }

  int _bulkTotalFor(int digit) =>
      _bids.where((b) => b.number == '$digit').fold(0, (s, b) => s + b.points);

  String _apiSessionFor(_BidEntry b) {
    if (_kind == GameBidKind.sangam ||
        const ['jodi', 'jodi_bulk', 'red_jodi', 'jodi_family'].contains(_modeKey)) {
      return 'full';
    }
    return b.type.toLowerCase().startsWith('close') ? 'close' : 'open';
  }

  Future<void> _submitToApi(BuildContext modalCtx, StateSetter setModalState) async {
    if (_submitting) return;
    final session = Get.find<AppSession>();
    if (_marketId <= 0) {
      Navigator.of(modalCtx).pop();
      return _error('Invalid market');
    }
    if (session.walletBalance.value < _totalPoints) {
      Navigator.of(modalCtx).pop();
      return _error('insufficient_balance'.tr);
    }

    setState(() => _submitting = true);
    if (modalCtx.mounted) setModalState(() {});
    try {
      final payload = {
        'market_id': _marketId,
        'bids': _bids
            .map((b) => {
                  'mode_key': _modeKey,
                  'session': _apiSessionFor(b),
                  'number_val': b.number,
                  'points': b.points,
                })
            .toList(),
      };
      final data = await session.api.post('/bids', payload);
      if (data is Map && data['wallet_balance'] != null) {
        session.updateBalance(double.tryParse('${data['wallet_balance']}') ?? session.walletBalance.value);
      } else {
        await session.refreshProfile();
      }
      if (modalCtx.mounted) {
        Navigator.of(modalCtx).pop();
      }
      if (mounted) {
        setState(() => _bids.clear());
        Get.snackbar('bid_placed'.tr, 'bid_placed_msg'.tr, snackPosition: SnackPosition.BOTTOM);
      }
    } on ApiException catch (e) {
      if (modalCtx.mounted) Navigator.of(modalCtx).pop();
      _error(e.message);
    } catch (_) {
      if (modalCtx.mounted) Navigator.of(modalCtx).pop();
      _error('Server unreachable');
    } finally {
      if (mounted) setState(() => _submitting = false);
      if (modalCtx.mounted) setModalState(() {});
    }
  }

  void _openConfirmModal() {
    if (_bids.isEmpty) return _error('add_at_least_one_bid'.tr);
    final session = Get.find<AppSession>();

    showDialog<void>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final totalPts = _totalPoints;
          final before = session.walletBalance.value;
          final after = before - totalPts;
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$_market - $_todayFormatted',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: Colors.black,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(ctx).pop(),
                          child: const Icon(Icons.close_rounded, color: Colors.black87),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    color: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                    child: Row(
                      children: [
                        Expanded(child: Text('pana_digit'.tr, style: _thStyle)),
                        Expanded(child: Text('point'.tr, style: _thStyle, textAlign: TextAlign.center)),
                        Expanded(child: Text('type'.tr, style: _thStyle, textAlign: TextAlign.center)),
                        SizedBox(width: 48, child: Text('delete'.tr, style: _thStyle, textAlign: TextAlign.center)),
                      ],
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _bids.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final b = _bids[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                          child: Row(
                            children: [
                              Expanded(child: Text(b.number, style: const TextStyle(fontWeight: FontWeight.w600))),
                              Expanded(child: Text('${b.points}', textAlign: TextAlign.center)),
                              Expanded(child: Text(b.type, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
                              SizedBox(
                                width: 48,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 20),
                                  onPressed: () {
                                    setState(() => _bids.removeAt(i));
                                    setModalState(() {});
                                    if (_bids.isEmpty) Navigator.of(ctx).pop();
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 16),
                  _SummaryRow(label: 'total_bids'.tr, value: '${_bids.length}'),
                  _SummaryRow(label: 'total_bid_amount'.tr, value: '₹$totalPts'),
                  _SummaryRow(label: 'wallet_before'.tr, value: '₹${session.formatBalance(before)}'),
                  _SummaryRow(label: 'wallet_after'.tr, value: '₹${session.formatBalance(after)}'),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: _submitting ? null : () => _submitToApi(ctx, setModalState),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text('submit'.tr, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static const _thStyle = TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700);

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFEEEEEE),
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: Get.back,
          ),
          title: Text(
            '$_market - ${_modeKey.tr}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w600),
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 5),
                  Obx(() => Text(
                        '₹${session.formatBalance()}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                      )),
                ],
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.centerLeft,
                          decoration: _boxDeco(),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Text(_todayFormatted, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                      if (!_side) const SizedBox(width: 10),
                      if (!_side) Expanded(
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: _boxDeco(),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _session,
                              isExpanded: true,
                              items: [
                                if (_openSessionOpen)
                                  const DropdownMenuItem(value: 'OPEN', child: Text('OPEN')),
                                if (_closeSessionOpen)
                                  const DropdownMenuItem(value: 'CLOSE', child: Text('CLOSE')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _session = v);
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_kind == GameBidKind.spdptp) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: _boxDeco(),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _checkBox('SP', _sp, (v) => setState(() => _sp = v ?? false)),
                          _checkBox('DP', _dp, (v) => setState(() => _dp = v ?? false)),
                          _checkBox('TP', _tp, (v) => setState(() => _tp = v ?? false)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_kind == GameBidKind.bulk) ...[
                    _labeledInput('enter_points'.tr, 'points_hint'.tr, _pointsCtrl),
                    const SizedBox(height: 14),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 1.9,
                      children: [
                        for (final d in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0])
                          _BulkDigitButton(
                            digit: d,
                            addedPoints: _bulkTotalFor(d),
                            onTap: () => _onBulkDigitTap(d),
                          ),
                      ],
                    ),
                  ] else ...[
                    _labeledInput(
                      _kind == GameBidKind.sangam ? 'open_pana'.tr : 'enter_digit'.tr,
                      'number_hint'.tr,
                      _digitCtrl,
                      maxLength: _side ? _sideDigits : null,
                    ),
                    if (_kind == GameBidKind.sangam) ...[
                      const SizedBox(height: 10),
                      _labeledInput('close_pana'.tr, 'number_hint'.tr, _extraDigitCtrl),
                    ],
                    const SizedBox(height: 10),
                    _labeledInput('enter_points'.tr, 'points_hint'.tr, _pointsCtrl),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: _addStandardBid,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text('add_btn'.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    color: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                    child: Row(
                      children: [
                        Expanded(child: Text('pana_digit'.tr, style: _thStyle)),
                        Expanded(child: Text('point'.tr, style: _thStyle, textAlign: TextAlign.center)),
                        Expanded(child: Text('type'.tr, style: _thStyle, textAlign: TextAlign.center)),
                        SizedBox(width: 48, child: Text('delete'.tr, style: _thStyle, textAlign: TextAlign.center)),
                      ],
                    ),
                  ),
                  if (_bids.isEmpty)
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 26),
                      alignment: Alignment.center,
                      child: Text(
                        'no_bids_added'.tr,
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  else
                    Container(
                      color: Colors.white,
                      child: Column(
                        children: [
                          for (var i = 0; i < _bids.length; i++) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(_bids[i].number, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  ),
                                  Expanded(
                                    child: Text('${_bids[i].points}', textAlign: TextAlign.center),
                                  ),
                                  Expanded(
                                    child: Text(_bids[i].type, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                                  ),
                                  SizedBox(
                                    width: 48,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 20),
                                      onPressed: () => setState(() => _bids.removeAt(i)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (i < _bids.length - 1) const Divider(height: 1),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.primary, width: 1.5)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('bids_label'.tr, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            Text('${_bids.length}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('points_hint'.tr, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            Text('$_totalPoints', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _openConfirmModal,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text('submit'.tr, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkBox(String label, bool val, ValueChanged<bool?> onChanged) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(value: val, activeColor: AppColors.primary, onChanged: onChanged),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      );

  Widget _labeledInput(String label, String hint, TextEditingController ctrl, {int? maxLength}) => Row(
        children: [
          SizedBox(
            width: 112,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
          Expanded(
            child: Container(
              height: 44,
              decoration: _boxDeco(),
              child: TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
                ],
                decoration: InputDecoration(
                  hintText: hint,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ),
          ),
        ],
      );

  BoxDecoration _boxDeco() => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      );
}

class _BulkDigitButton extends StatelessWidget {
  final int digit;
  final int addedPoints;
  final VoidCallback onTap;

  const _BulkDigitButton({
    required this.digit,
    required this.addedPoints,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$digit',
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
            ),
            if (addedPoints > 0)
              Positioned(
                top: 4,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$addedPoints',
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMuted))),
            Text(value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
