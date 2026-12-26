import 'package:flutter/material.dart';
import '../data/static_dashboard_data.dart';
import '../theme/app_theme.dart';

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
  final Set<String> _expanded = {};

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: AppColors.sidebarBg,
      child: Column(
        children: [
          // 70px top brand box (matches .navbar-brand-box)
          Container(
            height: 70,
            width: double.infinity,
            color: AppColors.sidebarBg,
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: StaticDashboardData.sidebarItems.length,
              itemBuilder: (context, index) {
                final item = StaticDashboardData.sidebarItems[index];
                final isActive = widget.activeTitle == item.title;
                final hasChildren = item.subItems.isNotEmpty;
                final isExpanded = _expanded.contains(item.title);

                return Column(
                  children: [
                    InkWell(
                      onTap: () {
                        if (hasChildren) {
                          setState(() {
                            if (isExpanded) {
                              _expanded.remove(item.title);
                            } else {
                              _expanded.add(item.title);
                            }
                          });
                        } else {
                          widget.onSelect(item.title);
                        }
                      },
                      child: Container(
                        color: isActive
                            ? AppColors.sidebarActiveBg
                            : Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 18,
                              color: isActive
                                  ? AppColors.sidebarTextActive
                                  : AppColors.sidebarIcon,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isActive
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                  color: isActive
                                      ? AppColors.sidebarTextActive
                                      : AppColors.sidebarText,
                                ),
                              ),
                            ),
                            if (hasChildren)
                              Icon(
                                isExpanded
                                    ? Icons.keyboard_arrow_down
                                    : Icons.keyboard_arrow_right,
                                size: 16,
                                color: AppColors.sidebarText,
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (hasChildren && isExpanded)
                      Container(
                        color: AppColors.sidebarActiveBg.withValues(alpha: 0.5),
                        child: Column(
                          children: item.subItems.map((sub) {
                            return InkWell(
                              onTap: () => widget.onSelect(sub),
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  left: 50,
                                  right: 16,
                                  top: 8,
                                  bottom: 8,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        sub,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.sidebarText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
