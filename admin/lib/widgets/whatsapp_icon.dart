import 'package:flutter/material.dart';

/// Authentic green circular WhatsApp icon badge (replaces generic chat icon across Admin Panel).
class WhatsAppIcon extends StatelessWidget {
  final double size;
  const WhatsAppIcon({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFF25D366),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.phone_rounded,
        size: size * 0.62,
        color: Colors.white,
      ),
    );
  }
}
