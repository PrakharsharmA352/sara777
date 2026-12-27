import 'package:flutter/material.dart';
import '../data/static_dashboard_data.dart';
import '../theme/app_theme.dart';

BoxDecoration skoteCardDecoration() {
  return BoxDecoration(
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
}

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
    final isNarrow = MediaQuery.of(context).size.width < 600;
    final bannerHeight = isNarrow ? 120.0 : 170.0;
    final avatarRadius = isNarrow ? 26.0 : 34.0;

    return Container(
      decoration: skoteCardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            children: [
              // Top soft-primary banner matching Skote .bg-soft-primary
              Container(
                width: double.infinity,
                height: bannerHeight,
                color: AppColors.softPrimary,
                padding: EdgeInsets.fromLTRB(
                  isNarrow ? 16 : 24,
                  isNarrow ? 16 : 20,
                  isNarrow ? 8 : 24,
                  0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome Back !',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: isNarrow ? 15 : 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Admin Dashboard',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Image.asset(
                        'assets/images/profile-img.png',
                        height: isNarrow ? 98 : 152,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.laptop_mac_rounded,
                          size: 46,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Bottom white section
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isNarrow ? 16 : 24,
                  isNarrow ? 16 : 22,
                  isNarrow ? 16 : 24,
                  isNarrow ? 20 : 28,
                ),
                child: Row(
                  children: [
                    SizedBox(width: isNarrow ? 76 : 220),
                    Expanded(
                      child: Wrap(
                        spacing: isNarrow ? 24 : 96,
                        runSpacing: 12,
                        children: [
                          _buildStatBlock('$approvedUsers', 'Approved Users', onTap: onApprovedTap),
                          _buildStatBlock('$unapprovedUsers', 'Unapproved Users', onTap: onUnapprovedTap),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Overlapping circular avatar on left
          Positioned(
            left: isNarrow ? 16 : 24,
            top: bannerHeight - avatarRadius,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFEFF2F7), width: 1),
                  ),
                  child: CircleAvatar(
                    radius: avatarRadius,
                    backgroundColor: AppColors.softPrimary,
                    backgroundImage: const AssetImage('assets/images/avatar-1.jpg'),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Admin',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBlock(String value, String label, {VoidCallback? onTap}) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: content,
        ),
      ),
    );
  }
}

class KpiStatCard extends StatelessWidget {
  final KpiCardData data;
  final VoidCallback? onTap;

  const KpiStatCard({super.key, required this.data, this.onTap});

  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: skoteCardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  data.value,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              data.icon,
              color: Colors.white,
              size: 22,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: card),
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
    final accentColor = AppColors.ankColors[ankNumber % 10];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: accentColor, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            child: Text(
              'Total Bids $totalBids',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            child: Column(
              children: [
                Text(
                  '$totalBidAmount',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Total Bid Amount',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            color: accentColor,
            padding: const EdgeInsets.symmetric(vertical: 8),
            alignment: Alignment.center,
            child: Text(
              'Ank $ankNumber',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
