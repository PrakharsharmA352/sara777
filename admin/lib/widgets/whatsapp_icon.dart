import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'skote_kit.dart';

/// Green outline WhatsApp glyph used beside phone numbers.
class WhatsAppIcon extends StatelessWidget {
  final double size;
  const WhatsAppIcon({super.key, this.size = 18});

  @override
  Widget build(BuildContext context) => Icon(Bx.whatsapp, size: size, color: AppColors.whatsappGreen);
}
