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
  final int totalUsers;
  final int activePlayers;
  const WelcomeBannerCard({
    super.key,
    this.totalUsers = 0,
    this.activePlayers = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: skoteCardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Column(
            children: [
              // Top soft-primary banner
              Container(
                width: double.infinity,
                color: AppColors.softPrimary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome Back !',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Admin Dashboard',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    // Flat desk-worker illustration placeholder
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.laptop_mac_rounded,
                        size: 46,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              // Bottom white section
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Row(
                  children: [
                    const SizedBox(width: 110),
                    Expanded(
                      child: Wrap(
                        spacing: 48,
                        runSpacing: 12,
                        children: [
                          _buildStatBlock('$totalUsers', 'Total Users'),
                          _buildStatBlock('$activePlayers', 'Today Players'),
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
            left: 20,
            top: 66,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppColors.cardBg,
                    shape: BoxShape.circle,
                  ),
                  child: const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.softPrimary,
                    child: Icon(
                      Icons.person,
                      size: 30,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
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

  Widget _buildStatBlock(String value, String label) {
    return Column(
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
  }
}

class KpiStatCard extends StatelessWidget {
  final KpiCardData data;

  const KpiStatCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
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
