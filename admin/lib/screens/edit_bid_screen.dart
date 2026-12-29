import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

/// Edit form for one bid, opened from User Bid History.
class EditBidScreen extends StatefulWidget {
  final Map<String, dynamic> bid;

  /// Called with true after saving, false when closed.
  final ValueChanged<bool> onDone;
  const EditBidScreen({super.key, required this.bid, required this.onDone});

  @override
  State<EditBidScreen> createState() => _EditBidScreenState();
}

class _EditBidScreenState extends State<EditBidScreen> {
  static const _labels = ['Open Digit', 'Close Digit', 'Open Pana', 'Close Pana'];

  final _points = TextEditingController();
  final _numbers = [for (final _ in _labels) TextEditingController()];
  late final List<String> _original = bidNumberCells(widget.bid);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void dispose() {
    for (final c in [_points, ..._numbers]) {
      c.dispose();
    }
    super.dispose();
  }

  void _reset() {
    _points.text = fmtNum(widget.bid['points']);
    for (final (i, c) in _numbers.indexed) {
      c.text = _original[i];
    }
  }

  void _toast(String msg) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// The edited parts in the order the bid stores them: open before close, with the bid's own separator.
  String get _number {
    final parts = [
      for (final i in const [0, 2, 1, 3])
        if (_original[i].isNotEmpty) _numbers[i].text.trim(),
    ];
    return parts.join('${widget.bid['number_val']}'.contains('-') ? '-' : '');
  }

  Future<void> _save() async {
    final points = double.tryParse(_points.text.trim()) ?? 0;
    if (points <= 0) return _toast('Enter valid points');
    setState(() => _saving = true);
    try {
      await AdminApi.instance.put('/admin/bids/${widget.bid['id']}', {'number_val': _number, 'points': points});
      _toast('Bid updated');
      if (mounted) widget.onDone(true);
    } catch (e) {
      _toast('$e');
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bid;
    Widget fixed(String label, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: SkField(label, SkFixed(text)),
        );
    // Only the parts this game type uses can be changed; the rest read NA.
    SkCol number(int i) => SkCol(
          6,
          SkField(
            _labels[i],
            _original[i].isEmpty
                ? const SkFixed('NA')
                : SkInput(_numbers[i], number: true, maxLength: _original[i].length),
          ),
        );

    return FractionallySizedBox(
      widthFactor: isPhone(context) ? 1 : 0.574,
      alignment: Alignment.centerLeft,
      child: SkCard(
        title: 'Edit Bid',
        bottom: 52,
        child: Padding(
          padding: EdgeInsets.only(right: isPhone(context) ? 0 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              fixed('User Name', '${b['user_name'] ?? ''} ( ${b['mobile'] ?? ''} )'),
              fixed('Game Name', '${b['market_name'] ?? ''}'),
              SkField('Points', SkInput(_points, number: true)),
              const SizedBox(height: 16),
              fixed('Game Type', fmtMode(b['mode_key'])),
              fixed('Session', b['session'] == 'full' ? 'NA' : fmtMode(b['session'])),
              SkGrid(cols: [number(2), number(0), number(3), number(1)]),
              const SizedBox(height: 16),
              Row(children: [
                SkButton(_saving ? 'Saving...' : 'Submit', onPressed: _saving ? null : _save),
                const SizedBox(width: 4),
                SkButton('Reset', color: AppColors.danger, onPressed: () => setState(_reset)),
                const SizedBox(width: 4),
                SkButton('Back', color: AppColors.textMuted, onPressed: () => widget.onDone(false)),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
