import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';

class TopHeader extends StatelessWidget {
  final VoidCallback onMenuTap;
  final VoidCallback onHomeTap;

  const TopHeader({
    super.key,
    required this.onMenuTap,
    required this.onHomeTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF12263F).withValues(alpha: 0.03),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          IconButton(
            onPressed: onMenuTap,
            icon: const Icon(Icons.menu, color: AppColors.textDark, size: 22),
            tooltip: 'Toggle Sidebar',
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onHomeTap,
            child: const Text(
              'Home',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          const Spacer(),
          PopupMenuButton<String>(
            offset: const Offset(0, 50),
            onSelected: (value) {
              if (value == 'Logout') {
                AdminApi.instance.logout();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'Logout',
                child: Row(
                  children: [
                    Icon(Icons.power_settings_new, size: 16, color: AppColors.danger),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(fontSize: 13, color: AppColors.danger)),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6F6F6),
                      shape: BoxShape.circle,
                    ),
                    child: const CircleAvatar(
                      radius: 17,
                      backgroundColor: AppColors.softPrimary,
                      backgroundImage: AssetImage('assets/images/avatar-1.jpg'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (MediaQuery.of(context).size.width >= 480)
                    Text(
                      AdminApi.instance.adminName,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                      ),
                    ),
                  const SizedBox(width: 4),
                  const Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
