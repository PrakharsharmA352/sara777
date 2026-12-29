import 'package:flutter/material.dart';

import '../services/admin_api.dart';
import '../theme/app_theme.dart';
import '../utils/web_actions.dart';
import 'skote_kit.dart';

class TopHeader extends StatefulWidget {
  /// Phone and tablet layout: no fullscreen button, and the menu's corner shows at the left.
  final bool compact;
  final VoidCallback onMenuTap;
  final VoidCallback onHomeTap;
  final VoidCallback onChangePasswordTap;

  const TopHeader({
    super.key,
    this.compact = false,
    required this.onMenuTap,
    required this.onHomeTap,
    required this.onChangePasswordTap,
  });

  @override
  State<TopHeader> createState() => _TopHeaderState();
}

class _TopHeaderState extends State<TopHeader> {
  static const _ink = Color(0xFF555B6D);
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
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.compact) const ColoredBox(color: AppColors.sidebarBg, child: SizedBox(width: 48)),
            Tooltip(
              message: 'Toggle Sidebar',
              child: InkWell(
                onTap: widget.onMenuTap,
                child: const SizedBox(width: 52, child: Center(child: _Bars(color: _ink))),
              ),
            ),
            InkWell(
              onTap: widget.onHomeTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  child: Text(
                    'Home',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
              ),
            ),
            const Spacer(),
            if (!widget.compact)
              Tooltip(
                message: _isFullscreen ? 'Exit Fullscreen' : 'Fullscreen',
                child: InkWell(
                  onTap: () {
                    toggleWebFullscreen();
                    setState(() => _isFullscreen = !_isFullscreen);
                  },
                  child: SizedBox(
                    width: 46,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Icon(_isFullscreen ? Bx.exitFullscreen : Bx.fullscreen, color: _ink, size: 22),
                    ),
                  ),
                ),
              ),
            _buildProfile(MediaQuery.of(context).size.width >= 1200),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildProfile(bool showName) {
    PopupMenuItem<String> item(String value, String label, IconData icon, Color iconColor, Color color) =>
        PopupMenuItem(
          value: value,
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontSize: 13, color: color)),
          ]),
        );

    return PopupMenuButton<String>(
      tooltip: '',
      offset: const Offset(0, 70),
      constraints: const BoxConstraints(minWidth: 190, maxWidth: 190),
      menuPadding: EdgeInsets.zero,
      onSelected: (value) {
        if (value == 'ChangePassword') {
          widget.onChangePasswordTap();
        } else if (value == 'Logout') {
          AdminApi.instance.logout();
        }
      },
      itemBuilder: (context) => [
        item('ChangePassword', 'Change Password', Bx.user, const Color(0xFF212529), const Color(0xFF212529)),
        const PopupMenuDivider(height: 1),
        item('Logout', 'Logout', Bx.powerOff, AppColors.danger, AppColors.danger),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(color: Color(0xFFF6F6F6), shape: BoxShape.circle),
              child: const CircleAvatar(
                radius: 15,
                backgroundColor: AppColors.softPrimary,
                backgroundImage: AssetImage('assets/images/avatar-1.jpg'),
              ),
            ),
            if (showName) ...[
              const SizedBox(width: 8),
              const Text('ADMIN', style: TextStyle(fontSize: 13, color: _ink)),
              const SizedBox(width: 4),
              const Icon(Bx.chevronDown, size: 13, color: _ink),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  final Color color;
  const _Bars({required this.color});

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(height: 3),
            Container(
              width: 14,
              height: 2.2,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(0.6)),
            ),
          ],
        ],
      );
}
