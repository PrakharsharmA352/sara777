import 'package:flutter/material.dart';

import '../data/matka_numbers.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

/// Reference chart of every playable number, grouped by game type.
class GameNumbersScreen extends StatelessWidget {
  const GameNumbersScreen({super.key});

  static const _heading = TextStyle(fontSize: 19.5, height: 1.2, fontWeight: FontWeight.w500);

  @override
  Widget build(BuildContext context) {
    const digits = MatkaNumbers.singleDigits;
    final pannas = MatkaNumbers.allPanas;
    return Container(
      width: double.infinity,
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.fromLTRB(32, 20, 32, 20),
      child: Column(
        children: [
          _section('Single Digit Number', [_numbers(digits)]),
          _section('Jodi Digit Numbers', [_numbers(MatkaNumbers.jodiDigits)]),
          _section('Single Pana Numbers', _byAnk(MatkaNumbers.singlePanas), large: true),
          _section('Double Pana Numbers', _byAnk(MatkaNumbers.doublePanas), large: true),
          _section('Tripple Pana Numbers', [_numbers(MatkaNumbers.triplePanas)], large: true),
          _section('Half Sangam Numbers', [..._group('Open Ank', digits), ..._group('Close Ank', pannas)], large: true),
          _section('Full Sangam Numbers', [..._group('Open Ank', pannas), ..._group('Close Ank', pannas)], large: true),
        ],
      ),
    );
  }

  List<Widget> _byAnk(List<String> pannas) => [
        for (final e in MatkaNumbers.groupByDigit(pannas).entries) ..._group('Single Ank', e.value, ank: e.key),
      ];

  List<Widget> _group(String title, List<String> numbers, {String? ank}) => [
        Padding(padding: const EdgeInsets.only(left: 20, top: 20), child: Text(title, style: _heading)),
        Padding(
          padding: const EdgeInsets.only(left: 20, top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (ank != null) _numbers([ank], color: AppColors.primary, bottom: 10),
              _numbers(numbers, top: ank == null ? 25 : 0),
            ],
          ),
        ),
      ];

  Widget _section(String title, List<Widget> children, {bool large = false}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: kGap),
      decoration: skoteCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            height: large ? 56 : 44,
            color: const Color(0xFFF6F6F6),
            padding: EdgeInsets.only(left: 20, bottom: large ? 8 : 0),
            alignment: Alignment.centerLeft,
            child: Text(title, style: large ? _heading : const TextStyle(fontSize: 13)),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _numbers(List<String> numbers, {Color color = AppColors.info, double top = 25, double bottom = 25}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(25, top, 25, bottom),
      child: Wrap(
        spacing: 13.5,
        runSpacing: 10,
        children: [
          for (final n in numbers)
            Container(
              width: 80,
              height: AppTheme.controlHeight,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: color.withValues(alpha: 0.65)),
              ),
              child: Text(n, style: TextStyle(fontSize: 13, color: color.withValues(alpha: 0.65))),
            ),
        ],
      ),
    );
  }
}
