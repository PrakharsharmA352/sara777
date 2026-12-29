import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import 'skote_kit.dart';

class TopHeader extends StatefulWidget {
  final VoidCallback onMenuTap;
  final VoidCallback onHomeTap;
  final VoidCallback onChangePasswordTap;
  final VoidCallback onRefreshTap;

  const TopHeader({
    super.key,
    required this.onMenuTap,
    required this.onHomeTap,
    required this.onChangePasswordTap,
    required this.onRefreshTap,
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
            icon: const Icon(Bx.menu, color: Color(0xFF555B6D), size: 24),
            tooltip: 'Toggle Sidebar',
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: widget.onHomeTap,
            child: const Text(
              'Home',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Refresh',
            onPressed: widget.onRefreshTap,
            icon: const Icon(Bx.refresh, color: Color(0xFF555B6D), size: 23),
          ),
          IconButton(
            tooltip: _isFullscreen ? 'Exit Fullscreen' : 'Fullscreen',
            onPressed: () {
              toggleWebFullscreen();
              setState(() => _isFullscreen = !_isFullscreen);
            },
            icon: Icon(
              _isFullscreen ? Bx.exitFullscreen : Bx.fullscreen,
              color: const Color(0xFF555B6D),
              size: 24,
            ),
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            tooltip: AdminApi.instance.adminName,
            offset: const Offset(0, 54),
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
                    Icon(Bx.user, size: 16, color: AppColors.textDark),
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
                    Icon(Bx.powerOff, size: 16, color: AppColors.danger),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(fontSize: 13, color: AppColors.danger)),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Color(0xFFF6F6F6), shape: BoxShape.circle),
                child: const CircleAvatar(
                  radius: 15,
                  backgroundColor: AppColors.softPrimary,
                  backgroundImage: AssetImage('assets/images/avatar-1.jpg'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
