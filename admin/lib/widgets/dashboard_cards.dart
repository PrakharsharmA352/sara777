import 'package:flutter/material.dart';

import '../data/static_dashboard_data.dart';
import '../theme/app_theme.dart';
import 'skote_kit.dart';

export 'skote_kit.dart';

class WelcomeBannerCard extends StatelessWidget {
  final int approvedUsers;
  final int unapprovedUsers;
  final VoidCallback? onApprovedTap;
  final VoidCallback? onUnapprovedTap;

  const WelcomeBannerCard({
    super.key,
    this.approvedUsers = 0,
    this.unapprovedUsers = 0,
    this.onApprovedTap,
    this.onUnapprovedTap,
  });

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width < 600;
    final bannerHeight = narrow ? 124.0 : 187.0;

    return Container(
      decoration: skoteCardDecoration(),
      clipBehavior: Clip.antiAlias,
      height: bannerHeight + (narrow ? 132 : 142),
      child: Stack(
        children: [
          Container(height: bannerHeight, color: AppColors.softPrimary),
          Positioned(
            right: narrow ? 6 : 14,
            top: narrow ? 26 : 18,
            height: bannerHeight - (narrow ? 26 : 18),
            child: Image.asset(
              'assets/images/profile-img.png',
              fit: BoxFit.fitHeight,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          const Positioned(
            left: 16,
            top: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome Back !',
                  style: TextStyle(color: AppColors.primary, fontSize: 16.25, fontWeight: FontWeight.w500),
                ),
                SizedBox(height: 5),
                Text('Admin Dashboard', style: TextStyle(color: AppColors.primary, fontSize: 13)),
              ],
            ),
          ),
          Positioned(
            left: 20,
            top: bannerHeight - 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Color(0xFFF6F6F6), shape: BoxShape.circle),
                  child: const CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.softPrimary,
                    backgroundImage: AssetImage('assets/images/avatar-1.jpg'),
                  ),
                ),
                const SizedBox(height: 30),
                const Text('Admin', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: bannerHeight + 22,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(flex: 35),
                Expanded(flex: 33, child: _stat('$approvedUsers', 'Approved Users', onApprovedTap)),
                Expanded(flex: 32, child: _stat('$unapprovedUsers', 'Unapproved Users', onUnapprovedTap)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label, VoidCallback? onTap) => InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
          ],
        ),
      );
}

class KpiStatCard extends StatelessWidget {
  final KpiCardData data;
  final VoidCallback? onTap;

  const KpiStatCard({super.key, required this.data, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: skoteCardDecoration(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        data.label,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(data.value, style: const TextStyle(fontSize: 19.5, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _KpiIcon(data.icon),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Round primary icon with the two diagonal light streaks.
class _KpiIcon extends StatelessWidget {
  final IconData icon;
  const _KpiIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    Widget streak(double width, double dx) => Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.rotate(
            angle: 0.56,
            child: Container(width: width, height: 80, color: Colors.white.withValues(alpha: 0.1)),
          ),
        );

    return Container(
      width: 48,
      height: 48,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
      child: OverflowBox(
        maxHeight: 80,
        child: Stack(
          alignment: Alignment.center,
          children: [
            streak(8, -12),
            streak(12, 2),
            Icon(icon, color: Colors.white, size: 24),
          ],
        ),
      ),
    );
  }
}

class SingleAnkCard extends StatelessWidget {
  final int ankNumber;
  final int totalBids;
  final int totalBidAmount;

  const SingleAnkCard({
    super.key,
    required this.ankNumber,
    this.totalBids = 0,
    this.totalBidAmount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.ankColors[ankNumber % 10];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: accent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 5),
          Text(
            'Total Bids $totalBids',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500, color: AppColors.primary),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Text('$totalBidAmount', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w500)),
            ),
          ),
          const Text('Total Bid Amount', textAlign: TextAlign.center, style: TextStyle(fontSize: 13)),
          const SizedBox(height: 8),
          Container(
            color: accent,
            height: 21,
            alignment: Alignment.center,
            child: Text('Ank $ankNumber', style: const TextStyle(fontSize: 13, height: 1.2, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
