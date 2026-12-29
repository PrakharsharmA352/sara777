import 'package:flutter/material.dart';

import '../data/matka_numbers.dart';
import '../theme/app_theme.dart';
import '../widgets/skote_kit.dart';

/// Reference chart of every playable number, grouped by game type.
class GameNumbersScreen extends StatelessWidget {
  const GameNumbersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SkCard(
      child: Column(
        children: [
          _section('Single Digit Number', MatkaNumbers.singleDigits),
          _section('Jodi Digit Numbers', MatkaNumbers.jodiDigits),
          _section('Single Pana Numbers', MatkaNumbers.singlePanas),
          _section('Double Pana Numbers', MatkaNumbers.doublePanas),
          _section('Triple Pana Numbers', MatkaNumbers.triplePanas),
        ],
      ),
    );
  }

  Widget _section(String title, List<String> numbers) {
    return Container(
      margin: const EdgeInsets.only(bottom: kGap),
      decoration: skoteCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: const Color(0xFFF6F6F6),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            child: Text(title, style: const TextStyle(fontSize: 13)),
          ),
          Padding(
            padding: const EdgeInsets.all(kGap),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                for (final n in numbers)
                  Container(
                    width: 80,
                    height: AppTheme.controlHeight,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.info.withValues(alpha: 0.7)),
                    ),
                    child: Text(n, style: const TextStyle(fontSize: 13, color: AppColors.info)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
