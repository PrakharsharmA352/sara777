import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/support_helper.dart';
import '../app/theme.dart';
import '../controllers/app_session.dart';

/// "Contact Us" screen backed by dynamic app_settings.
class ContactUsScreen extends StatelessWidget {
  const ContactUsScreen({super.key});

  Future<void> _call(String number) async {
    final clean = number.replaceAll(RegExp(r'\D'), '');
    final uri = Uri.parse('tel:+91$clean');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _email(String email) async {
    final uri = Uri.parse('mailto:$email');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: AppColors.primary,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: Get.back,
          ),
          title: Text(
            'contact_us'.tr,
            style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500),
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
            child: Obx(() {
              final wa = session.whatsappSupport;
              final call = session.callNumber;
              final mail = session.supportEmail;

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppColors.gradient,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 8, offset: Offset(0, 3))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'support_title'.tr,
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 16),
                    _ContactTile(
                      title: 'whatsapp_1'.tr,
                      value: '+91 $wa',
                      icon: const FaIcon(FontAwesomeIcons.whatsapp, color: Colors.white, size: 22),
                      onTap: () => SupportHelper.openSupportMessage(customPhone: wa),
                    ),
                    _ContactTile(
                      title: 'call_label'.tr,
                      value: '+91 $call',
                      icon: const Icon(Icons.call_rounded, color: Colors.white, size: 22),
                      onTap: () => _call(call),
                    ),
                    _ContactTile(
                      title: 'email_address'.tr,
                      value: mail,
                      icon: const Icon(Icons.email_outlined, color: Colors.white, size: 22),
                      onTap: () => _email(mail),
                    ),
                    _ContactTile(
                      title: 'send_sms'.tr,
                      value: '+91 $wa',
                      icon: const Icon(Icons.sms_outlined, color: Colors.white, size: 22),
                      onTap: () => SupportHelper.openSupportMessage(preferSms: true, customPhone: wa),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final String title;
  final String value;
  final Widget icon;
  final VoidCallback onTap;

  const _ContactTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        subtitle: Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 15.5, fontWeight: FontWeight.w700),
        ),
        trailing: icon,
      ),
    );
  }
}
