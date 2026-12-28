import 'package:flutter/material.dart';

import '../data/matka_numbers.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard_cards.dart';

/// Standard Matka Game Numbers chart reference (Single Digit, Jodi, Single/Double/Triple Pana).
class GameNumbersScreen extends StatefulWidget {
  const GameNumbersScreen({super.key});

  @override
  State<GameNumbersScreen> createState() => _GameNumbersScreenState();
}

class _GameNumbersScreenState extends State<GameNumbersScreen> {
  int _tab = 0; // 0: Single Digit, 1: Jodi, 2: Single Pana, 3: Double Pana, 4: Triple Pana

  static const _tabs = [
    'Single Digit',
    'Jodi Digit',
    'Single Pana',
    'Double Pana',
    'Triple Pana',
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('GAME NUMBERS', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Text('Games Management  /  Game Numbers', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          decoration: skoteCardDecoration(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(_tabs.length, (i) {
                  final selected = _tab == i;
                  return ChoiceChip(
                    label: Text(
                      _tabs[i],
                      style: TextStyle(fontSize: 12.5, color: selected ? Colors.white : AppColors.textDark),
                    ),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    onSelected: (_) => setState(() => _tab = i),
                  );
                }),
              ),
              const SizedBox(height: 20),
              if (_tab == 0) _numberGrid('Single Digits (0-9)', MatkaNumbers.singleDigits),
              if (_tab == 1) _numberGrid('Jodi Digits (00-99)', MatkaNumbers.jodiDigits),
              if (_tab == 2) _groupedPanaView('Single Pana (120)', MatkaNumbers.groupByDigit(MatkaNumbers.singlePanas)),
              if (_tab == 3) _groupedPanaView('Double Pana (90)', MatkaNumbers.groupByDigit(MatkaNumbers.doublePanas)),
              if (_tab == 4) _numberGrid('Triple Pana (10)', MatkaNumbers.triplePanas),
            ],
          ),
        ),
      ],
    );
  }

  Widget _numberGrid(String title, List<String> nums) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: nums
              .map((n) => Container(
                    width: 54,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.softPrimary.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      n,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.primary),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _groupedPanaView(String title, Map<String, List<String>> grouped) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        ...grouped.entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
                    child: Text('Ank ${e.key}',
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: e.value
                        .map((p) => Container(
                              width: 58,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F9FA),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: Text(p, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ))
                        .toList(),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}
