import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';

class TopHeader extends StatefulWidget {
  final VoidCallback onMenuTap;
  final VoidCallback onHomeTap;
  final VoidCallback onChangePasswordTap;

  const TopHeader({
    super.key,
    required this.onMenuTap,
    required this.onHomeTap,
    required this.onChangePasswordTap,
  });

  @override
  State<TopHeader> createState() => _TopHeaderState();
}

class _TopHeaderState extends State<TopHeader> {
  bool _isFullscreen = false;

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
            onPressed: widget.onMenuTap,
            icon: const Icon(Icons.menu, color: AppColors.textDark, size: 22),
            tooltip: 'Toggle Sidebar',
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: widget.onHomeTap,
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
          IconButton(
            tooltip: _isFullscreen ? 'Exit Fullscreen' : 'Fullscreen',
            onPressed: () {
              toggleWebFullscreen();
              setState(() => _isFullscreen = !_isFullscreen);
            },
            icon: Icon(
              _isFullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
              color: const Color(0xFF555B6D),
              size: 24,
            ),
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            offset: const Offset(0, 50),
            onSelected: (value) {
              if (value == 'ChangePassword') {
                widget.onChangePasswordTap();
              } else if (value == 'Logout') {
                AdminApi.instance.logout();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'ChangePassword',
                child: Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.textDark),
                    SizedBox(width: 8),
                    Text('Change Password', style: TextStyle(fontSize: 13, color: AppColors.textDark)),
                  ],
                ),
              ),
              PopupMenuDivider(),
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
