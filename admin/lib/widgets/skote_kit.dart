import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/web_actions.dart';

/// Boxicons glyphs used across the admin console (assets/fonts/boxicons.ttf, MIT/OFL).
class Bx {
  static const String _f = 'Boxicons';
  static const IconData homeCircle = IconData(0xeb14, fontFamily: _f);
  static const IconData userDetail = IconData(0xeee6, fontFamily: _f);
  static const IconData bullseye = IconData(0xea0e, fontFamily: _f);
  static const IconData file = IconData(0xead5, fontFamily: _f);
  static const IconData wallet = IconData(0xec78, fontFamily: _f);
  static const IconData cog = IconData(0xea6e, fontFamily: _f);
  static const IconData user = IconData(0xec63, fontFamily: _f);
  static const IconData tag = IconData(0xebcc, fontFamily: _f);
  static const IconData userCheck = IconData(0xec64, fontFamily: _f);
  static const IconData fullscreen = IconData(0xeaeb, fontFamily: _f);
  static const IconData exitFullscreen = IconData(0xeacb, fontFamily: _f);
  static const IconData chevronDown = IconData(0xea4a, fontFamily: _f);
  static const IconData powerOff = IconData(0xebc8, fontFamily: _f);
  static const IconData whatsapp = IconData(0xe98a, fontFamily: _f);
  static const IconData menu = IconData(0xeb5f, fontFamily: _f);
  static const IconData calendar = IconData(0xea15, fontFamily: _f);
  static const IconData eye = IconData(0xeeaa, fontFamily: _f);
  static const IconData refresh = IconData(0xebd9, fontFamily: _f);
}

const double kGap = 24;

BoxDecoration skoteCardDecoration() => BoxDecoration(
      color: AppColors.cardBg,
      borderRadius: BorderRadius.circular(4),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF12263F).withValues(alpha: 0.03),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
    );

// ---------------------------------------------------------------------------
// Formatting
// ---------------------------------------------------------------------------

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _p2(int n) => n.toString().padLeft(2, '0');

String isoToday() => DateTime.now().toIso8601String().split('T').first;

/// Non-breaking space, so a date or a time never splits across lines in a table cell.
const _nb = '\u00A0';

/// "29 Dec 2026"; returns the raw text when it is not a date.
String fmtDay(Object? raw) {
  final d = DateTime.tryParse('${raw ?? ''}');
  return d == null ? '${raw ?? ''}' : '${_p2(d.day)}$_nb${_months[d.month - 1]}$_nb${d.year}';
}

/// "03:01 AM"; empty when the value has no parsable time.
String fmtTime(Object? raw) {
  final d = DateTime.tryParse('${raw ?? ''}');
  if (d == null) return '';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${_p2(h)}:${_p2(d.minute)}$_nb${d.hour < 12 ? 'AM' : 'PM'}';
}

String fmtDateTime(Object? raw) {
  final t = fmtTime(raw);
  return t.isEmpty ? '${raw ?? ''}' : '${fmtDay(raw)}, $t';
}

/// Drops a meaningless ".00" from API decimals.
String fmtNum(Object? raw) {
  final n = num.tryParse('${raw ?? 0}');
  if (n == null) return '${raw ?? ''}';
  return n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
}

/// "single_digits" -> "Single Digits".
String fmtMode(Object? raw) => '${raw ?? ''}'
    .split('_')
    .where((w) => w.isNotEmpty)
    .map((w) => w.length <= 2 || w == 'upi' ? w.toUpperCase() : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');

// ---------------------------------------------------------------------------
// Layout
// ---------------------------------------------------------------------------

class SkCard extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final Widget child;

  const SkCard({super.key, this.title, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: skoteCardDecoration(),
      padding: EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 14 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null || trailing != null) ...[
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (title != null) SkCardTitle(title!),
                  if (trailing != null) trailing!,
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class SkCardTitle extends StatelessWidget {
  final String text;
  const SkCardTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textDark));
}

class SkLoadingCard extends StatelessWidget {
  const SkLoadingCard({super.key});

  @override
  Widget build(BuildContext context) => const SkCard(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Center(child: CircularProgressIndicator(strokeWidth: 3)),
        ),
      );
}

class SkPageTitle extends StatelessWidget {
  final String title;
  final String parent;
  final String? current;
  final Widget? trailing;

  const SkPageTitle({super.key, required this.title, required this.parent, this.current, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: kGap),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(title.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(parent, style: const TextStyle(fontSize: 13)),
                const Text('   /   ', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                if (current != null) Text(current!, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                if (trailing != null) trailing!,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One cell of a [SkGrid], sized in twelfths like a Bootstrap column.
class SkCol {
  final int span;
  final Widget child;
  const SkCol(this.span, this.child);
}

/// Responsive 12-column row: real spans on wide cards, 2-up on tablets, stacked on phones.
class SkGrid extends StatelessWidget {
  final List<SkCol> cols;
  final double gap;
  final double runGap;

  const SkGrid({super.key, required this.cols, this.gap = kGap, this.runGap = 16});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        double widthFor(int span) {
          final s = w >= 640 ? span : (w >= 400 ? math.max(span, 6) : 12);
          return ((w + gap) * math.min(s, 12) / 12 - gap).floorToDouble();
        }

        return Wrap(
          spacing: gap,
          runSpacing: runGap,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [for (final col in cols) SizedBox(width: widthFor(col.span), child: col.child)],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Form controls
// ---------------------------------------------------------------------------

class SkField extends StatelessWidget {
  final String label;
  final Widget child;
  const SkField(this.label, this.child, {super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          child,
        ],
      );
}

class SkInput extends StatelessWidget {
  final TextEditingController controller;
  final String? hint;
  final bool number;
  final bool obscure;
  final bool readOnly;
  final int maxLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const SkInput(
    this.controller, {
    super.key,
    this.hint,
    this.number = false,
    this.obscure = false,
    this.readOnly = false,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      obscureText: obscure,
      readOnly: readOnly,
      maxLines: maxLines,
      maxLength: maxLength,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      keyboardType: number ? TextInputType.number : null,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(hintText: hint, counterText: ''),
    );
    return maxLines == 1 ? SizedBox(height: AppTheme.controlHeight, child: field) : field;
  }
}

/// Date box shown as dd/mm/yyyy. [value] and [onChanged] use ISO yyyy-MM-dd; empty means "all dates".
class SkDate extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const SkDate({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final d = DateTime.tryParse(value);
    return Semantics(
      button: true,
      label: 'Choose date',
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: () async {
          final last = DateTime.now().add(const Duration(days: 1));
          final first = DateTime(2024);
          var initial = d ?? DateTime.now();
          if (initial.isAfter(last)) initial = last;
          if (initial.isBefore(first)) initial = first;
          final picked =
              await showDatePicker(context: context, initialDate: initial, firstDate: first, lastDate: last);
          if (picked != null) onChanged(picked.toIso8601String().split('T').first);
        },
        child: Container(
          height: AppTheme.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.inputBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  d == null ? 'All dates' : '${_p2(d.day)}/${_p2(d.month)}/${d.year}',
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: TextStyle(fontSize: 13, color: d == null ? AppColors.textMuted : AppColors.textDark),
                ),
              ),
              const Icon(Bx.calendar, size: 16, color: AppColors.textDark),
            ],
          ),
        ),
      ),
    );
  }
}

class SkSelect<T> extends StatelessWidget {
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?> onChanged;
  final String? hint;

  const SkSelect({super.key, required this.value, required this.items, required this.onChanged, this.hint});

  @override
  Widget build(BuildContext context) {
    // A value that is not in the list would trip DropdownButton's assertion.
    final known = items.any((e) => e.$1 == value);
    return Container(
      height: AppTheme.controlHeight,
      padding: const EdgeInsets.only(left: 12, right: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: known ? value : null,
          isExpanded: true,
          isDense: true,
          menuMaxHeight: 360,
          focusColor: Colors.transparent,
          icon: const Icon(Bx.chevronDown, size: 18, color: AppColors.textDark),
          hint: hint == null
              ? null
              : Text(hint!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
          style: DefaultTextStyle.of(context).style.copyWith(fontSize: 13, color: AppColors.textDark),
          items: [
            for (final e in items)
              DropdownMenuItem<T>(
                value: e.$1,
                child: Text(e.$2, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// Market dropdown entries, optionally with an "all" row (id 0) first.
List<(int, String)> marketOptions(List<Map<String, dynamic>> markets, {String? all}) => [
      if (all != null) (0, all),
      for (final m in markets) (int.tryParse('${m['id']}') ?? 0, '${m['name']}'),
    ];

class SkButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final bool small;
  final bool outline;
  final bool block;

  const SkButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.color = AppColors.primary,
    this.small = false,
    this.outline = false,
    this.block = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = Size(block ? double.infinity : 0, small ? 25 : AppTheme.controlHeight);
    // Full-width buttons take their size from the column, so padding only guards the edges.
    final pad = EdgeInsets.symmetric(horizontal: block ? 4 : (small ? 8 : 14));
    final text = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1, style: TextStyle(fontSize: small ? 11.5 : 13)),
    );
    if (outline) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: onPressed == null ? AppColors.inputBorder : color),
          minimumSize: size,
          padding: pad,
        ),
        child: text,
      );
    }
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        disabledBackgroundColor: color.withValues(alpha: 0.6),
        disabledForegroundColor: Colors.white,
        minimumSize: size,
        padding: pad,
      ),
      child: text,
    );
  }
}

Future<bool> skConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String yes = 'Yes',
  Color color = AppColors.primary,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Text(message)),
      actions: [
        SkButton('No', color: AppColors.textMuted, onPressed: () => Navigator.of(ctx).pop(false)),
        SkButton(yes, color: color, onPressed: () => Navigator.of(ctx).pop(true)),
      ],
    ),
  );
  return ok == true;
}

// ---------------------------------------------------------------------------
// Data display
// ---------------------------------------------------------------------------

class SkBadge extends StatelessWidget {
  final String text;
  final Color color;
  const SkBadge(this.text, this.color, {super.key});

  /// Wallet request states, worded as on the client's reference panel.
  factory SkBadge.request(Object? status) => switch ('$status') {
        'approved' => const SkBadge('success', AppColors.success),
        'rejected' => const SkBadge('decline', AppColors.danger),
        _ => SkBadge('$status', AppColors.warning),
      };

  factory SkBadge.bid(Object? status) => switch ('$status') {
        'won' => const SkBadge('won', AppColors.success),
        'lost' => const SkBadge('lost', AppColors.danger),
        'reverted' => const SkBadge('reverted', AppColors.textMuted),
        _ => SkBadge('$status', AppColors.warning),
      };

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(fontSize: 10.5, height: 1.3, fontWeight: FontWeight.w500, color: Colors.white),
        ),
      );
}

class SkLink extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const SkLink(this.text, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.primary)),
      );
}

/// Mobile number with the WhatsApp shortcut underneath.
class SkMobile extends StatelessWidget {
  final String mobile;
  const SkMobile(this.mobile, {super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(mobile, style: const TextStyle(fontSize: 13)),
          if (mobile.isNotEmpty)
            Tooltip(
              message: 'Open WhatsApp',
              child: InkWell(
                onTap: () => openExternalUrl('https://api.whatsapp.com/send?phone=91$mobile'),
                child: const Padding(
                  padding: EdgeInsets.only(top: 3, right: 4),
                  child: Icon(Bx.whatsapp, size: 19, color: AppColors.whatsappGreen),
                ),
              ),
            ),
        ],
      );
}

/// Bordered, striped table. Cells may be a String or any Widget.
/// Columns size to their content and stretch to fill; below [minWidth] it scrolls sideways.
class SkTable extends StatefulWidget {
  final List<String> headers;
  final List<List<Object>> rows;
  final double minWidth;
  final String empty;
  final bool striped;

  const SkTable({
    super.key,
    required this.headers,
    required this.rows,
    this.minWidth = 680,
    this.empty = 'No records found',
    this.striped = true,
  });

  @override
  State<SkTable> createState() => _SkTableState();
}

class _SkTableState extends State<SkTable> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  static Widget _cell(Object c, {bool head = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          heightFactor: 1,
          child: c is Widget
              ? c
              : Text('$c', style: TextStyle(fontSize: 13, fontWeight: head ? FontWeight.w600 : FontWeight.w400)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: AppColors.borderLight);
    return LayoutBuilder(
      builder: (context, c) {
        final width = math.max(c.maxWidth, widget.minWidth);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Scrollbar(
              controller: _scroll,
              thumbVisibility: width > c.maxWidth,
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.only(bottom: width > c.maxWidth ? 10 : 0),
                child: SizedBox(
                  width: width,
                  child: Table(
                    defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
                    columnWidths: widget.headers.first == '#' ? const {0: IntrinsicColumnWidth()} : null,
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    border: const TableBorder(top: side, left: side, right: side, bottom: side, verticalInside: side),
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: AppColors.borderLight, width: 2)),
                        ),
                        children: [for (final h in widget.headers) _cell(h, head: true)],
                      ),
                      for (final (i, r) in widget.rows.indexed)
                        TableRow(
                          decoration: BoxDecoration(
                            color: widget.striped && i.isEven ? AppColors.stripe : Colors.white,
                            border: const Border(bottom: side),
                          ),
                          children: [for (final v in r) _cell(v)],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (widget.rows.isEmpty)
              Container(
                width: double.infinity,
                color: AppColors.stripe,
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                child: Text(widget.empty, style: const TextStyle(fontSize: 13)),
              ),
          ],
        );
      },
    );
  }
}
