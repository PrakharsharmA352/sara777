import 'package:flutter/material.dart';

import '../app/theme.dart';

/// Gradient primary button.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const PrimaryButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) => Container(
        height: 56,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: AppColors.gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppColors.primary.withAlpha(80), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Center(
              child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: .4)),
            ),
          ),
        ),
      );
}

/// Soft illustration placeholder: layered circles + icon.
class Illustration extends StatelessWidget {
  final IconData icon;
  final double size;
  const Illustration({super.key, required this.icon, this.size = 160});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          Container(decoration: const BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle)),
          Container(
            width: size * .72,
            height: size * .72,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [
              BoxShadow(color: AppColors.primary.withAlpha(40), blurRadius: 24, offset: const Offset(0, 10)),
            ]),
          ),
          Container(
            width: size * .46,
            height: size * .46,
            decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle),
            child: Icon(icon, size: size * .24, color: Colors.white),
          ),
        ]),
      );
}

/// Sara777 brand wordmark: orange circle behind "S", overline above "ara", and orange "777".
class SaraWordmark extends StatelessWidget {
  final double fontSize;
  const SaraWordmark({super.key, this.fontSize = 22});

  @override
  Widget build(BuildContext context) {
    final circleSize = fontSize * 2.0;
    final barHeight = (fontSize * 0.085).clamp(2.0, 4.5);
    final baseStyle = TextStyle(
      fontSize: fontSize,
      height: 1.0,
      fontWeight: FontWeight.w600,
      color: const Color(0xFF1E1E1E),
      letterSpacing: -0.4,
    );

    return SizedBox(
      height: circleSize,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Container(
            width: circleSize,
            height: circleSize,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: circleSize * 0.28),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('S', style: baseStyle),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Text('ara', style: baseStyle),
                    Positioned(
                      top: fontSize * 0.04,
                      left: fontSize * 0.02,
                      right: 0,
                      child: Container(
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E1E),
                          borderRadius: BorderRadius.circular(barHeight),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(width: fontSize * 0.14),
                Text(
                  '777',
                  style: baseStyle.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Curved orange header used by Funds and My Bids sections.
class CurvedHeader extends StatelessWidget {
  final String title;
  final double leftPadding;
  const CurvedHeader({super.key, required this.title, this.leftPadding = 77});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      height: 64 + topPad,
      padding: EdgeInsets.only(top: topPad, left: leftPadding, right: 20),
      alignment: Alignment.centerLeft,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(48)),
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Action card with orange left strip, circular orange icon, title/subtitle, and chevron.
class FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 6, offset: Offset(0, 3)),
          ],
        ),
        child: Container(
          margin: const EdgeInsets.only(left: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                child: Row(children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                    child: Icon(icon, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(subtitle, style: const TextStyle(fontSize: 14.5, color: Color(0xFF616161))),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(color: Color(0xFFEEEEEE), shape: BoxShape.circle),
                    child: const Icon(Icons.chevron_right_rounded, color: Colors.black, size: 28),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}
