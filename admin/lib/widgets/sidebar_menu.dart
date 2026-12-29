import 'package:flutter/material.dart';

import '../data/static_dashboard_data.dart';
import '../theme/app_theme.dart';
import 'skote_kit.dart';

class SidebarMenu extends StatefulWidget {
  final String activeTitle;
  final ValueChanged<String> onSelect;

  const SidebarMenu({
    super.key,
    required this.activeTitle,
    required this.onSelect,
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
            Container(
              height: 70,
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x33FFFFFF)))),
            ),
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
    final lit = open || widget.activeTitle == item.title;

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
                    for (final sub in item.subItems)
                      InkWell(
                        hoverColor: Colors.white10,
                        onTap: () => widget.onSelect(sub.id),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(55, 6.5, 16, 6.5),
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
                    const SizedBox(height: 4),
                  ],
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
