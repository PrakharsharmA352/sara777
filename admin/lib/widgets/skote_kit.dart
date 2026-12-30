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
  static const IconData home = IconData(0xede7, fontFamily: _f);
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

/// [fmtDay] for narrow phone columns, where it may take two lines.
String fmtDayCell(BuildContext context, Object? raw) =>
    isPhone(context) ? fmtDay(raw).replaceAll(_nb, ' ') : fmtDay(raw);

/// "03:01 AM"; empty when the value has no parsable time.
String fmtTime(Object? raw) {
  final d = DateTime.tryParse('${raw ?? ''}');
  if (d == null) return '';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${_p2(h)}:${_p2(d.minute)}$_nb${d.hour < 12 ? 'AM' : 'PM'}';
}

/// "15:01:22".
String fmtClock(Object? raw) => '${raw ?? ''}'.split(RegExp('[ T]')).last.split('.').first;

/// "29 Dec 2026 , 03:01 AM".
String fmtDateTime(Object? raw, {String separator = '$_nb, '}) {
  final t = fmtTime(raw);
  return t.isEmpty ? '${raw ?? ''}' : '${fmtDay(raw)}$separator$t';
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

/// A bid's number split over the Open Digit / Close Digit / Open Paana / Close Panna columns.
List<String> bidNumberCells(Map<String, dynamic> bid) {
  final number = '${bid['number_val'] ?? ''}'.replaceAll(' ', '');
  final cells = ['', '', '', ''];
  void put(String part, {required bool open}) {
    if (part.isEmpty) return;
    cells[(part.length >= 3 ? 2 : 0) + (open ? 0 : 1)] = part;
  }

  if (number.contains('-')) {
    final i = number.indexOf('-');
    put(number.substring(0, i), open: true);
    put(number.substring(i + 1), open: false);
  } else if (number.length == 2) {
    put(number[0], open: true);
    put(number[1], open: false);
  } else {
    put(number, open: bid['session'] != 'close' && bid['mode_key'] != 'right_digit');
  }
  return cells;
}

// ---------------------------------------------------------------------------
// Layout. Sizes below are measured from the client's reference panel.
// ---------------------------------------------------------------------------

/// Below the reference's tablet breakpoint, where its columns stack.
bool isPhone(BuildContext context) => MediaQuery.sizeOf(context).width < 768;

class SkCard extends StatelessWidget {
  final String? title;
  final Widget? trailing;

  /// Space between the title and [child].
  final double titleGap;
  final double bottom;

  /// Extra side margin, used where the reference nests a card inside a row.
  final double inset;
  final Widget child;

  const SkCard({
    super.key,
    this.title,
    this.trailing,
    this.titleGap = 7,
    this.bottom = 20,
    this.inset = 0,
    required this.child,
  });

  /// Filter form card: title, one row of fields, room below for messages.
  const SkCard.filter({super.key, required String this.title, this.titleGap = 7, this.bottom = 52, required this.child})
      : trailing = null,
        inset = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: inset),
      decoration: skoteCardDecoration(),
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            trailing == null ? SkCardTitle(title!) : Row(children: [Expanded(child: SkCardTitle(title!)), trailing!]),
            SizedBox(height: titleGap),
          ],
          child,
        ],
      ),
    );
  }
}

/// Settings form: a form card nested in the page card, labels indented by 12.
class SkFormCard extends StatelessWidget {
  final List<List<Widget>> sections;
  final double bottom;
  const SkFormCard({super.key, required this.sections, this.bottom = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          for (final children in sections)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: skoteCardDecoration(),
              padding: EdgeInsets.fromLTRB(20, 35, 20, bottom),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
            ),
        ],
      ),
    );
  }
}

class SkCardTitle extends StatelessWidget {
  final String text;
  const SkCardTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 18),
        // Sits 1px low in its line box, matching the browser's baseline.
        child: Transform.translate(
          offset: const Offset(0, 1),
          child: Text(
            text,
            maxLines: isPhone(context) ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, height: 1.2, fontWeight: FontWeight.w600, color: AppColors.textDark),
          ),
        ),
      );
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

  /// Makes the parent breadcrumb a link.
  final VoidCallback? onParent;

  const SkPageTitle({super.key, required this.title, required this.parent, this.current, this.trailing, this.onParent});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: kGap),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(fontSize: 16, height: 1.2, fontWeight: FontWeight.w600),
            ),
          ),
          InkWell(onTap: onParent, child: Text(parent, style: const TextStyle(fontSize: 13))),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text('/', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ),
          if (current != null) Text(current!, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          if (trailing != null) trailing!,
        ],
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

/// 12-column row with a 24px gutter; stacks below the tablet breakpoint.
class SkGrid extends StatelessWidget {
  final List<SkCol> cols;
  final double runGap;
  final WrapCrossAlignment align;

  const SkGrid({super.key, required this.cols, this.runGap = 16, this.align = WrapCrossAlignment.end});

  @override
  Widget build(BuildContext context) {
    final stacked = isPhone(context);
    return LayoutBuilder(
      builder: (context, c) {
        double widthFor(int span) => stacked ? c.maxWidth : ((c.maxWidth + kGap) * span / 12 - kGap - 0.01);
        return Wrap(
          spacing: kGap,
          runSpacing: runGap,
          crossAxisAlignment: align,
          children: [
            for (final col in cols)
              Padding(
                // Buttons have an empty label above them, which shows once the row stacks.
                padding: EdgeInsets.only(top: stacked && col.child is SkButton ? 27.6 : 0),
                child: SizedBox(width: widthFor(col.span), child: col.child),
              ),
          ],
        );
      },
    );
  }
}

/// Date + Filter + Clear strip that sits directly on the page background.
class SkDateFilterBar extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilter;
  final VoidCallback onClear;

  /// The history reports start 12px further left than the request pages.
  final bool bleed;

  const SkDateFilterBar({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onFilter,
    required this.onClear,
    this.bleed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 15.5, bottom: 47),
      child: LayoutBuilder(
        builder: (context, c) {
          final field = SkField('Date', SkDate(value: value, onChanged: onChanged));
          final filter = SkButton('Filter', onPressed: onFilter);
          final clear = SkButton('Clear', color: AppColors.danger, onPressed: onClear);
          if (isPhone(context)) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: (c.maxWidth + kGap) * 8 / 12 - kGap, child: field),
                const SizedBox(width: kGap),
                Padding(
                  padding: const EdgeInsets.only(top: 24.6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [filter, const SizedBox(height: 16), clear],
                  ),
                ),
              ],
            );
          }
          final buttons = Row(mainAxisSize: MainAxisSize.min, children: [filter, const SizedBox(width: 3), clear]);
          final total = c.maxWidth + (bleed ? 48 : kGap);
          return Transform.translate(
            offset: Offset(bleed ? -12 : 0, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SizedBox(width: total * 8 / 12 - kGap, child: field),
                const SizedBox(width: kGap),
                Padding(padding: const EdgeInsets.only(bottom: 3.5), child: buttons),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Form controls
// ---------------------------------------------------------------------------

class SkField extends StatelessWidget {
  final String label;
  final Widget child;
  final double indent;
  final FontWeight weight;

  /// Where the reference's narrower label column makes a long label wrap.
  final double? labelWidth;
  const SkField(this.label, this.child, {super.key, this.indent = 0, this.weight = FontWeight.w500, this.labelWidth});

  /// Field inside a [SkFormCard].
  const SkField.form(this.label, this.child, {super.key, bool bold = false, this.labelWidth})
      : indent = 12,
        weight = bold ? FontWeight.w700 : FontWeight.w500;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: indent),
            child: SizedBox(
              width: labelWidth,
              child: Text(label, style: TextStyle(fontSize: 13, height: 1.5, fontWeight: weight)),
            ),
          ),
          const SizedBox(height: 8.6),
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
  final bool enabled;
  final int maxLines;
  final int? maxLength;
  final double height;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const SkInput(
    this.controller, {
    super.key,
    this.hint,
    this.number = false,
    this.obscure = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.maxLength,
    this.height = AppTheme.controlHeight,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      enabled: enabled,
      obscureText: obscure,
      readOnly: readOnly,
      maxLines: maxLines,
      maxLength: maxLength,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      keyboardType: number ? TextInputType.number : null,
      textAlignVertical: TextAlignVertical.center,
      style: TextStyle(fontSize: 13, color: enabled ? AppColors.textDark : AppColors.textMuted),
      decoration: InputDecoration(
        hintText: hint,
        counterText: '',
        // The compact search box is shorter than the theme's padding allows for.
        contentPadding: height < AppTheme.controlHeight ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4) : null,
        fillColor: enabled ? Colors.white : AppColors.borderLight,
      ),
    );
    return maxLines == 1 ? SizedBox(height: height, child: field) : field;
  }
}

/// A value shown in a field's place that cannot be edited.
class SkFixed extends StatelessWidget {
  final String text;
  const SkFixed(this.text, {super.key});

  @override
  Widget build(BuildContext context) => _box(
        color: const Color(0xFFE9E9E9),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
        ),
      );
}

/// A reference-panel field the server has no support for yet: same place, not editable.
class SkUnavailable extends StatelessWidget {
  final String text;
  final Widget? icon;
  const SkUnavailable(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: kUnavailable,
        child: _box(
          color: AppColors.borderLight,
          child: Row(children: [
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              ),
            ),
            if (icon != null) icon!,
          ]),
        ),
      );
}

const String kUnavailable = 'Not available on the server yet';

Widget _box({required Widget child, Color color = Colors.white, double left = 13, double right = 13}) => Container(
      height: AppTheme.controlHeight,
      padding: EdgeInsets.only(left: left, right: right),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: child,
    );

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
          final picked = await showDatePicker(
            context: context,
            initialDate: initial,
            firstDate: first,
            lastDate: last,
            builder: (context, child) => _LargerCalendar(child: child!),
          );
          if (picked != null) onChanged(picked.toIso8601String().split('T').first);
        },
        child: _box(
          right: 14,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  d == null ? 'dd/mm/yyyy' : '${_p2(d.day)}/${_p2(d.month)}/${d.year}',
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  softWrap: false,
                  style: const TextStyle(fontSize: 13, letterSpacing: 0.35, color: AppColors.textDark),
                ),
              ),
              const CustomPaint(size: Size(15, 15), painter: _CalendarPainter()),
            ],
          ),
        ),
      ),
    );
  }
}

/// The calendar a quarter bigger, or as big as the window allows.
class _LargerCalendar extends StatelessWidget {
  final Widget child;
  const _LargerCalendar({required this.child});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Flutter's own calendar sizes, by the shape of the window.
    final calendar = size.width > size.height ? const Size(496, 346) : const Size(328, 512);
    final fit = math.min((size.width - 16) / calendar.width, (size.height - 16) / calendar.height);
    return Transform.scale(scale: fit.clamp(1.0, 1.25), child: child);
  }
}

/// On phones, lays its child out as on a wider screen and shrinks it to fit; two fingers zoom in.
class SkWideOnPhone extends StatelessWidget {
  static const double _width = 760;
  final Widget child;
  const SkWideOnPhone({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!isPhone(context)) return child;
    final media = MediaQuery.of(context);
    return FittedBox(
      fit: BoxFit.fitWidth,
      child: MediaQuery(
        data: media.copyWith(size: Size(_width + 2 * kGap, media.size.height)),
        child: SizedBox(width: _width, child: child),
      ),
    );
  }
}

/// Time box shown as hh:mm AM/PM; [value] and [onChanged] use HH:mm:ss.
/// File chooser drawn like the browser's own inside a form field.
class SkFile extends StatelessWidget {
  final String? name;
  final VoidCallback onTap;
  const SkFile({super.key, required this.name, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onTap,
        child: _box(
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Container(
              height: 26,
              padding: const EdgeInsets.symmetric(horizontal: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFEFEFEF),
                border: Border.all(color: const Color(0xFF767676)),
                borderRadius: BorderRadius.circular(2.5),
              ),
              child: const Center(
                widthFactor: 1,
                child: Text('Choose file', style: TextStyle(fontSize: 13, height: 1.2, color: Colors.black)),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: SizedBox(
                height: 26,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    name ?? 'No file chosen',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, height: 1.2, color: AppColors.textDark),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

class SkTime extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const SkTime({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final shown = fmtTime('2000-01-01 $value');
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () async {
        final parts = value.split(':').map(int.tryParse).toList();
        final picked = await showTimePicker(
          context: context,
          initialTime: parts.length >= 2 && parts[0] != null && parts[1] != null
              ? TimeOfDay(hour: parts[0]!, minute: parts[1]!)
              : TimeOfDay.now(),
        );
        if (picked != null) onChanged('${_p2(picked.hour)}:${_p2(picked.minute)}:00');
      },
      child: _box(
        right: 16,
        child: Row(children: [
          Expanded(child: Text(shown.isEmpty ? '--:-- --' : shown, style: const TextStyle(fontSize: 13))),
          const Icon(Icons.access_time, size: 14, color: Colors.black),
        ]),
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
    return _box(
      left: 16,
      right: 4,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: known ? value : null,
          isExpanded: true,
          isDense: true,
          menuMaxHeight: 360,
          focusColor: Colors.transparent,
          icon: const Padding(
            padding: EdgeInsets.only(left: 4),
            child: CustomPaint(size: Size(8, 5), painter: _ChevronPainter()),
          ),
          hint: hint == null
              ? null
              : Text(
                  hint!,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: const TextStyle(fontSize: 13, color: AppColors.textDark),
                ),
          style: DefaultTextStyle.of(context).style.copyWith(fontSize: 13, color: AppColors.textDark),
          items: [
            for (final e in items)
              DropdownMenuItem<T>(
                value: e.$1,
                child: Text(e.$2, maxLines: 1, softWrap: false, overflow: TextOverflow.clip),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// Market dropdown entries, optionally with an "all" row (id 0) first.
List<(int, String)> marketOptions(List<Map<String, dynamic>> markets, {String? all, bool times = false}) => [
      if (all != null) (0, all),
      for (final m in markets)
        (
          int.tryParse('${m['id']}') ?? 0,
          times ? '${m['name']} ( ${_hhmm(m['open_time'])} - ${_hhmm(m['close_time'])} )' : '${m['name']}',
        ),
    ];

String _hhmm(Object? time) => '$time'.length >= 5 ? '$time'.substring(0, 5) : '${time ?? ''}';

enum SkSize { normal, small, tiny }

class SkButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final SkSize size;
  final bool outline;
  final bool block;

  const SkButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.color = AppColors.primary,
    this.size = SkSize.normal,
    this.outline = false,
    this.block = false,
  });

  /// Shown where the reference has a button the server cannot serve yet.
  const SkButton.unavailable(this.label,
      {super.key, this.color = AppColors.danger, this.size = SkSize.normal, this.outline = false})
      : onPressed = null,
        block = false;

  @override
  Widget build(BuildContext context) {
    final (height, pad, font) = switch (size) {
      SkSize.normal => (AppTheme.controlHeight, 13.0, 13.0),
      SkSize.small => (26.5, 9.0, 11.375),
      SkSize.tiny => (20.5, 7.0, 11.375),
    };
    final minimum = Size(block ? double.infinity : 0, height);
    final padding = EdgeInsets.symmetric(horizontal: block ? 4 : pad);
    final text = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1, style: TextStyle(fontSize: font, height: 1.3)),
    );
    final button = outline
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: color,
              disabledForegroundColor: color,
              side: BorderSide(color: color),
              minimumSize: minimum,
              maximumSize: Size(double.infinity, height),
              padding: padding,
            ),
            child: text,
          )
        : ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              disabledBackgroundColor: color,
              disabledForegroundColor: Colors.white,
              minimumSize: minimum,
              maximumSize: Size(double.infinity, height),
              padding: padding,
            ),
            child: text,
          );
    return onPressed == null ? Opacity(opacity: 0.65, child: button) : button;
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

/// Right-hand slide-in panel with the dark title bar.
Future<void> showSkDrawer(BuildContext context, {required String title, required WidgetBuilder builder}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 250),
    transitionBuilder: (_, a, __, child) => SlideTransition(
      position:
          Tween(begin: const Offset(1, 0), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)),
      child: child,
    ),
    pageBuilder: (ctx, _, __) {
      final screen = MediaQuery.of(ctx).size.width;
      return Align(
        alignment: Alignment.centerRight,
        child: Material(
          color: Colors.white,
          child: SizedBox(
            width: screen < 768 ? screen : screen * 5 / 12,
            height: double.infinity,
            child: Column(
              children: [
                Container(
                  height: 56.5,
                  color: AppColors.sidebarBg,
                  padding: const EdgeInsets.only(left: 16, right: 6),
                  child: Row(children: [
                    Expanded(
                      child: Text(title,
                          style: const TextStyle(fontSize: 16.25, fontWeight: FontWeight.w500, color: Colors.white)),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, size: 17, color: Colors.white),
                    ),
                  ]),
                ),
                Expanded(
                  child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: builder(ctx)),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Multi-line editor with the reference's toolbar.
///
/// The player app shows this content as plain text, so the tools that work on
/// plain text (lists, undo, redo) are live and the rich-text ones are greyed out.
class SkEditor extends StatefulWidget {
  final TextEditingController controller;
  final bool enabled;

  /// Adds the image / quote / table / media / undo tools.
  final bool full;
  const SkEditor(this.controller, {super.key, this.enabled = true, this.full = false});

  @override
  State<SkEditor> createState() => _SkEditorState();
}

class _SkEditorState extends State<SkEditor> {
  final _undo = UndoHistoryController();

  @override
  void dispose() {
    _undo.dispose();
    super.dispose();
  }

  void _prefixLines(String Function(int index) prefix) {
    var n = 0;
    final lines = widget.controller.text.split('\n').map((line) {
      final bare = line.replaceFirst(RegExp(r'^\s*(•|\d+\.)\s+'), '');
      return bare.trim().isEmpty ? line : '${prefix(n++)}$bare';
    });
    final next = lines.join('\n');
    // Choosing the active list style again removes it.
    final text = next == widget.controller.text
        ? next.split('\n').map((l) => l.replaceFirst(RegExp(r'^\s*(•|\d+\.)\s+'), '')).join('\n')
        : next;
    widget.controller.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: Color(0xFFC4C4C4));
    Widget tool(IconData icon, String tip, [VoidCallback? onTap]) => Tooltip(
          message: tip,
          child: InkWell(
            onTap: widget.enabled ? onTap : null,
            child: SizedBox(
              width: 34,
              height: 30,
              child: Icon(icon, size: 19, color: onTap != null && widget.enabled ? Colors.black87 : Colors.black38),
            ),
          ),
        );
    const divider = SizedBox(height: 32, child: VerticalDivider(width: 5, thickness: 1, color: Color(0xFFC4C4C4)));

    return LayoutBuilder(builder: (context, c) => _frame(line, tool, divider, c.maxWidth < 480));
  }

  Widget _frame(
    BorderSide line,
    Widget Function(IconData, String, [VoidCallback?]) tool,
    Widget divider,
    bool narrow,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: widget.enabled ? Colors.white : AppColors.borderLight,
        border: Border.fromBorderSide(line),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 39,
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(color: const Color(0xFFFAFAFA), border: Border(bottom: line)),
            child: ValueListenableBuilder(
              valueListenable: _undo,
              builder: (context, history, _) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    const SizedBox(width: 13),
                    const SizedBox(width: 110, child: Text('Paragraph', style: TextStyle(fontSize: 13))),
                    const CustomPaint(size: Size(9, 5), painter: _ChevronPainter()),
                    const SizedBox(width: 11),
                    divider,
                    tool(Icons.format_bold, 'Bold'),
                    tool(Icons.format_italic, 'Italic'),
                    tool(Icons.link, 'Link'),
                    tool(Icons.format_list_bulleted, 'Bulleted List', () => _prefixLines((_) => '• ')),
                    tool(Icons.format_list_numbered, 'Numbered List', () => _prefixLines((i) => '${i + 1}. ')),
                    divider,
                    tool(Icons.format_indent_decrease, 'Decrease indent'),
                    tool(Icons.format_indent_increase, 'Increase indent'),
                    divider,
                    if (widget.full) ...[
                      tool(Icons.image, 'Insert image'),
                      tool(Icons.format_quote, 'Block quote'),
                      tool(Icons.table_chart_outlined, 'Insert table'),
                      tool(Icons.smart_display_outlined, 'Insert media'),
                    ],
                    if (widget.full || !narrow) tool(Icons.undo, 'Undo', history.canUndo ? _undo.undo : null),
                    if (widget.full || !narrow) tool(Icons.redo, 'Redo', history.canRedo ? _undo.redo : null),
                  ],
                ),
              ),
            ),
          ),
          TextField(
            controller: widget.controller,
            undoController: _undo,
            enabled: widget.enabled,
            minLines: 2,
            maxLines: null,
            style: const TextStyle(fontSize: 13, height: 2.9),
            decoration: const InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small native-looking checkbox / radio used in the forms and the games table.
class SkCheck extends StatelessWidget {
  final bool value;
  final bool radio;
  final String? label;
  final bool enabled;
  final VoidCallback? onTap;
  const SkCheck({super.key, required this.value, this.radio = false, this.label, this.enabled = true, this.onTap});

  @override
  Widget build(BuildContext context) {
    final fill = enabled ? const Color(0xFF0075FF) : AppColors.textMuted;
    final box = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 13,
          height: 13,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: value && !radio ? fill : Colors.white,
            shape: radio ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: radio ? null : BorderRadius.circular(2.5),
            border: Border.all(color: value ? fill : const Color(0xFF767676)),
          ),
          child: !value
              ? null
              : radio
                  ? Container(width: 7, height: 7, decoration: BoxDecoration(color: fill, shape: BoxShape.circle))
                  : const Icon(Icons.check, size: 11, color: Colors.white),
        ),
        if (label != null) ...[
          const SizedBox(width: 7),
          Text(label!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ],
    );
    if (onTap == null || !enabled) return box;
    return Semantics(
      checked: value,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(3),
        // A larger area to tap than the 13px box.
        child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: box),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Data display
// ---------------------------------------------------------------------------

class SkBadge extends StatelessWidget {
  final String text;
  final Color color;
  final Color textColor;
  const SkBadge(this.text, this.color, {super.key, this.textColor = Colors.white});

  /// Wallet request states, worded as on the reference panel.
  factory SkBadge.request(Object? status, {bool darkText = false}) {
    final (text, color) = switch ('$status') {
      'approved' => ('success', AppColors.success),
      'rejected' => ('decline', AppColors.danger),
      _ => ('$status', AppColors.warning),
    };
    return SkBadge(text, color, textColor: darkText ? AppColors.textDark : Colors.white);
  }

  @override
  Widget build(BuildContext context) => Container(
        height: 15.5,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3.5)),
        child: Center(
          widthFactor: 1,
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(fontSize: 9.75, height: 1.2, fontWeight: FontWeight.w600, color: textColor),
          ),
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
        child: Text(text, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.primary)),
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
          Text(mobile, style: const TextStyle(fontSize: 13, height: 1.5)),
          if (mobile.isNotEmpty)
            Tooltip(
              message: 'Open WhatsApp',
              child: InkWell(
                onTap: () => openExternalUrl('https://api.whatsapp.com/send?phone=91$mobile'),
                child: const SizedBox(
                  height: 26.8,
                  child: Icon(Bx.whatsapp, size: 18, color: AppColors.whatsappGreen),
                ),
              ),
            ),
        ],
      );
}

/// A widget cell with the value used for sorting and searching.
class SkCell {
  final Widget child;
  final Object? key;
  const SkCell(this.child, this.key);

  /// Date cell that sorts by its raw value.
  static SkCell text(String shown, Object? key) =>
      SkCell(Text(shown, style: const TextStyle(fontSize: 13, height: 1.5)), key);
}

Object _keyOf(Object cell) => switch (cell) {
      SkCell(:final key) => key ?? '',
      SkLink(:final text) => text,
      SkMobile(:final mobile) => mobile,
      SkBadge(:final text) => text,
      _ => cell,
    };

int _compareCells(Object a, Object b) {
  final x = '${_keyOf(a)}', y = '${_keyOf(b)}';
  final nx = num.tryParse(x), ny = num.tryParse(y);
  return nx != null && ny != null ? nx.compareTo(ny) : x.toLowerCase().compareTo(y.toLowerCase());
}

/// Content-sized column that takes spare width in proportion to its content, as browsers do.
class _AutoColumn extends IntrinsicColumnWidth {
  const _AutoColumn();

  @override
  double? flex(Iterable<RenderBox> cells) {
    var w = 1.0;
    for (final c in cells) {
      w = math.max(w, c.getMaxIntrinsicWidth(double.infinity));
    }
    return w;
  }
}

class SkFooter {
  final Color color;
  final String text;
  const SkFooter(this.color, this.text);
}

/// Bordered table. Cells are a String, a Widget or an [SkCell].
class SkTable extends StatefulWidget {
  final List<String> headers;
  final List<List<Object>> rows;

  /// Scrolls sideways below this width.
  final double minWidth;
  final String? empty;
  final bool striped;

  /// Adds the sort arrows; clicking a header sorts [rows].
  final bool sortable;
  final SkFooter? footer;

  const SkTable({
    super.key,
    required this.headers,
    required this.rows,
    this.minWidth = 640,
    this.empty,
    this.striped = true,
    this.sortable = false,
    this.footer,
  });

  @override
  State<SkTable> createState() => _SkTableState();
}

class _SkTableState extends State<SkTable> {
  final _scroll = ScrollController();
  int _column = 0;
  bool _ascending = true;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _pad(Widget child, {double right = 7}) => Padding(
        padding: EdgeInsets.fromLTRB(7, 7.5, right, 7.5),
        child: Align(alignment: Alignment.centerLeft, widthFactor: 1, heightFactor: 1, child: child),
      );

  Widget _cell(Object c) => _pad(switch (c) {
        SkCell(:final child) => child,
        Widget() => c,
        _ => Text('$c', style: const TextStyle(fontSize: 13, height: 1.5)),
      });

  Widget _header(int i) {
    final text = Text(
      widget.headers[i],
      style: const TextStyle(fontSize: 13, height: 1.5, fontWeight: FontWeight.w600),
    );
    if (!widget.sortable) {
      return TableCell(verticalAlignment: TableCellVerticalAlignment.bottom, child: _pad(text));
    }
    final direction = _column != i ? 0 : (_ascending ? 1 : -1);
    return TableCell(
      verticalAlignment: TableCellVerticalAlignment.bottom,
      child: InkWell(
        onTap: () => setState(() {
          _ascending = _column == i ? !_ascending : true;
          _column = i;
        }),
        child: CustomPaint(foregroundPainter: _SortPainter(direction), child: _pad(text, right: 26)),
      ),
    );
  }

  List<List<Object>> get _sorted {
    if (!widget.sortable || (_column == 0 && _ascending)) return widget.rows;
    final rows = [...widget.rows];
    rows.sort((a, b) => _compareCells(a[_column], b[_column]) * (_ascending ? 1 : -1));
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    const side = BorderSide(color: AppColors.borderLight);
    return LayoutBuilder(
      builder: (context, c) {
        // Phones wrap cells more, as the reference does, so less has to be scrolled.
        final width = math.max(c.maxWidth, widget.minWidth * (isPhone(context) ? 0.78 : 1));
        final overflow = width > c.maxWidth;
        final rows = _sorted;
        final footer = widget.footer;
        return Scrollbar(
          controller: _scroll,
          thumbVisibility: overflow,
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.only(bottom: overflow ? 10 : 0),
            child: SizedBox(
              width: width,
              child: Column(
                children: [
                  Table(
                    defaultColumnWidth: const _AutoColumn(),
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    border: const TableBorder(top: side, left: side, right: side, verticalInside: side),
                    children: [
                      TableRow(
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: AppColors.borderLight, width: 2)),
                        ),
                        children: [for (var i = 0; i < widget.headers.length; i++) _header(i)],
                      ),
                      for (final (i, r) in rows.indexed)
                        TableRow(
                          decoration: BoxDecoration(
                            color: widget.striped && i.isEven ? AppColors.stripe : Colors.white,
                            border: const Border(bottom: side),
                          ),
                          children: [for (final v in r) _cell(v)],
                        ),
                    ],
                  ),
                  if (rows.isEmpty && widget.empty != null)
                    Container(
                      height: 34.5,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.stripe,
                        border: Border(left: side, right: side, bottom: side),
                      ),
                      child: Text(widget.empty!, style: const TextStyle(fontSize: 13)),
                    ),
                  if (footer != null)
                    Container(
                      height: 33.5,
                      color: footer.color,
                      padding: const EdgeInsets.symmetric(horizontal: 96),
                      alignment: Alignment.centerLeft,
                      child: Text(footer.text,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Compact "Search:" box above data tables.
class SkTableSearch extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  const SkTableSearch(this.controller, {super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Search:', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          SizedBox(width: 134, child: SkInput(controller, height: 27, onChanged: onChanged)),
        ],
      );
}

/// "Showing 1 to 25 of 51 entries" with Previous / 1 2 3 / Next.
class SkPager extends StatelessWidget {
  final int page;
  final int pageSize;
  final int total;
  final ValueChanged<int> onPage;

  const SkPager({super.key, required this.page, required this.pageSize, required this.total, required this.onPage});

  @override
  Widget build(BuildContext context) {
    final last = math.max(1, (total / pageSize).ceil());
    final from = total == 0 ? 0 : (page - 1) * pageSize + 1;
    final to = math.min(page * pageSize, total);

    // First, last and the pages around the current one; 0 marks a gap.
    final pages = <int>[];
    if (total > 0) {
      for (var p = 1; p <= last; p++) {
        if (p == 1 ||
            p == last ||
            (p - page).abs() <= 1 ||
            (page <= 3 && p <= 5) ||
            (page >= last - 2 && p >= last - 4)) {
          if (pages.isNotEmpty && p - pages.last > 1) pages.add(0);
          pages.add(p);
        }
      }
    }

    Widget cell(String text, {VoidCallback? onTap, bool active = false, bool last = false}) => InkWell(
          onTap: onTap,
          child: Container(
            height: 33.5,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? AppColors.primary : Colors.white,
              border: Border(right: last ? BorderSide.none : const BorderSide(color: AppColors.inputBorder)),
            ),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: active
                    ? Colors.white
                    : onTap == null
                        ? AppColors.inputBorder
                        : AppColors.textMuted,
              ),
            ),
          ),
        );

    final buttons = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(4)),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          cell('Previous', onTap: page > 1 ? () => onPage(page - 1) : null),
          for (final p in pages)
            p == 0 ? cell('…') : cell('$p', active: p == page, onTap: p == page ? null : () => onPage(p)),
          cell('Next', onTap: page < last ? () => onPage(page + 1) : null, last: true),
        ],
      ),
    );

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: isPhone(context) ? WrapAlignment.center : WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        // Wide enough to give the buttons a line of their own on phones.
        spacing: isPhone(context) ? 40 : 0,
        runSpacing: 10,
        children: [
          Text('Showing $from to $to of $total entries', style: const TextStyle(fontSize: 13)),
          buttons,
        ],
      ),
    );
  }
}

/// Self-contained table with page size, search, sorting and paging.
class SkDataTable extends StatefulWidget {
  final List<String> headers;
  final List<List<Object>> rows;
  final double minWidth;
  final SkFooter? footer;

  const SkDataTable({super.key, required this.headers, required this.rows, this.minWidth = 640, this.footer});

  @override
  State<SkDataTable> createState() => _SkDataTableState();
}

class _SkDataTableState extends State<SkDataTable> {
  final _search = TextEditingController();
  int _size = 10;
  int _page = 1;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final rows = q.isEmpty
        ? widget.rows
        : widget.rows.where((r) => r.any((c) => '${_keyOf(c)}'.toLowerCase().contains(q))).toList();
    final page = math.min(_page, math.max(1, (rows.length / _size).ceil()));
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: isPhone(context) ? WrapAlignment.center : WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 40,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Show ', style: TextStyle(fontSize: 13)),
                  PopupMenuButton<int>(
                    tooltip: 'Rows per page',
                    onSelected: (v) => setState(() {
                      _size = v;
                      _page = 1;
                    }),
                    itemBuilder: (_) => [
                      for (final n in const [10, 25, 50, 100]) PopupMenuItem(value: n, height: 34, child: Text('$n')),
                    ],
                    child: Container(
                      width: 55,
                      height: 27,
                      padding: const EdgeInsets.only(left: 8, right: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.inputBorder),
                      ),
                      child: Row(children: [
                        Expanded(child: Text('$_size', style: const TextStyle(fontSize: 11.375))),
                        const CustomPaint(size: Size(8, 10), painter: _UpDownPainter()),
                      ]),
                    ),
                  ),
                  const Text(' entries', style: TextStyle(fontSize: 13)),
                ],
              ),
              SkTableSearch(_search, onChanged: (_) => setState(() => _page = 1)),
            ],
          ),
        ),
        const SizedBox(height: 14.5),
        SkTable(
          headers: widget.headers,
          rows: rows.skip((page - 1) * _size).take(_size).toList(),
          minWidth: widget.minWidth,
          sortable: true,
          empty: 'No data available in table',
          footer: widget.footer,
        ),
        const SizedBox(height: 9),
        SkPager(page: page, pageSize: _size, total: rows.length, onPage: (p) => setState(() => _page = p)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Small glyphs drawn to match the browser's native controls
// ---------------------------------------------------------------------------

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint()
      ..color = const Color(0xFF3B3F44)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(s.width / 2, s.height - 0.6)
        ..lineTo(s.width, 0),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CalendarPainter extends CustomPainter {
  const _CalendarPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final fill = Paint()..color = Colors.black;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0.75, 1.75, s.width - 1.5, s.height - 2.5), const Radius.circular(1)),
      Paint()
        ..color = Colors.black
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawRect(Rect.fromLTWH(0.5, 1.5, s.width - 1, 3), fill);
    canvas.drawRect(const Rect.fromLTWH(2, 0, 1.5, 2), fill);
    canvas.drawRect(Rect.fromLTWH(s.width - 3.5, 0, 1.5, 2), fill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _UpDownPainter extends CustomPainter {
  const _UpDownPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint()..color = const Color(0xFF343A40);
    canvas.drawPath(
      Path()
        ..moveTo(0, 4)
        ..lineTo(s.width / 2, 0)
        ..lineTo(s.width, 4)
        ..close()
        ..moveTo(0, 6)
        ..lineTo(s.width / 2, 10)
        ..lineTo(s.width, 6)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The pair of up/down arrows at the right of a sortable header.
class _SortPainter extends CustomPainter {
  /// 1 ascending, -1 descending, 0 not sorted by this column.
  final int direction;
  const _SortPainter(this.direction);

  @override
  void paint(Canvas canvas, Size s) {
    void arrow(double x, bool up, bool on) {
      final paint = Paint()
        ..color = AppColors.textDark.withValues(alpha: on ? 1 : 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;
      final cy = s.height - 21.5, tip = up ? cy - 5 : cy + 5, back = up ? 3.0 : -3.0;
      canvas.drawPath(
        Path()
          ..moveTo(x, cy - 5)
          ..lineTo(x, cy + 5)
          ..moveTo(x - 2.5, tip + back)
          ..lineTo(x, tip)
          ..lineTo(x + 2.5, tip + back),
        paint,
      );
    }

    arrow(s.width - 18, true, direction == 1);
    arrow(s.width - 12, false, direction == -1);
  }

  @override
  bool shouldRepaint(covariant _SortPainter old) => old.direction != direction;
}
