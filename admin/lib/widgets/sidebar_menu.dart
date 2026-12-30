import 'package:flutter/material.dart';

import '../data/static_dashboard_data.dart';
import '../theme/app_theme.dart';
import 'skote_kit.dart';

class SidebarMenu extends StatefulWidget {
  final String activeTitle;
  final ValueChanged<String> onSelect;

  /// Results still to be declared, shown as a count beside Declare Result.
  final int overdueResults;

  const SidebarMenu({
    super.key,
    required this.activeTitle,
    required this.onSelect,
    this.overdueResults = 0,
  });

  @override
  State<SidebarMenu> createState() => _SidebarMenuState();
}

class _SidebarMenuState extends State<SidebarMenu> {
  /// Accordion: one open group at a time.
  String? _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = _groupOf(widget.activeTitle);
  }

  @override
  void didUpdateWidget(covariant SidebarMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeTitle != widget.activeTitle) _expanded = _groupOf(widget.activeTitle);
  }

  static String? _groupOf(String id) {
    for (final item in StaticDashboardData.sidebarItems) {
      if (item.subItems.any((s) => s.id == id)) return item.title;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sidebarBg,
      child: SizedBox(
        width: 250,
        child: Column(
          children: [
            // On phones the menu slides in under the 70px header, so its first item starts below it.
            SizedBox(height: MediaQuery.sizeOf(context).width >= 992 ? 12 : 69),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [for (final item in StaticDashboardData.sidebarItems) _buildItem(item)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(SidebarItemData item) {
    final hasChildren = item.subItems.isNotEmpty;
    final open = hasChildren && _expanded == item.title;
    // The reference keeps Dashboard lit on every page, next to the open group.
    final lit = open || widget.activeTitle == item.title || item.title == 'Dashboard';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          hoverColor: Colors.white10,
          onTap: hasChildren
              ? () => setState(() => _expanded = open ? null : item.title)
              : () => widget.onSelect(item.title),
          child: SizedBox(
            height: 45,
            child: Row(
              children: [
                const SizedBox(width: 24),
                Icon(item.icon, size: 20, color: lit ? Colors.white : AppColors.sidebarIcon),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(fontSize: 13, color: lit ? Colors.white : AppColors.sidebarText),
                  ),
                ),
                if (item.title == 'Declare Result' && widget.overdueResults > 0)
                  Tooltip(
                    message: '${widget.overdueResults} result(s) past their time and not declared',
                    child: SizedBox()?? SkBadge('${widget.overdueResults}', AppColors.danger),
                  ),
                if (hasChildren)
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(Bx.chevronDown, size: 18, color: lit ? Colors.white : AppColors.sidebarText),
                  ),
                const SizedBox(width: 23),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.topCenter,
          child: open
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 1),
                    for (final sub in item.subItems)
                      InkWell(
                        hoverColor: Colors.white10,
                        onTap: () => widget.onSelect(sub.id),
                        child: Container(
                          height: 32.2,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.only(left: 56, right: 16),
                          child: Text(
                            sub.label,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.5,
                              color: widget.activeTitle == sub.id ? Colors.white : AppColors.sidebarSubText,
                            ),
                          ),
                        ),
                      ),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
