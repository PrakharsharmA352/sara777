import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/app_session.dart';

/// Launches a support message to Sara777's official support number from dynamic settings.
class SupportHelper {
  static String get phone => Get.isRegistered<AppSession>()
      ? Get.find<AppSession>().whatsappSupport
      : '8824143770';

  static const String countryCode = '91';
  static const String defaultMessage = 'Hello Sara777 Support, I need help.';

  static Future<void> openSupportMessage({bool preferSms = false, String? customPhone}) async {
    final target = (customPhone ?? phone).replaceAll(RegExp(r'\D'), '');
    final numOnly = target.length == 10 ? '$countryCode$target' : target;
    final encoded = Uri.encodeComponent(defaultMessage);

    if (!preferSms) {
      final waApp = Uri.parse('whatsapp://send?phone=$numOnly&text=$encoded');
      if (await _tryLaunch(waApp)) return;

      final waWeb = Uri.parse('https://wa.me/$numOnly?text=$encoded');
      if (await _tryLaunch(waWeb)) return;
    }

    final sms = Uri.parse('sms:+$numOnly?body=$encoded');
    if (await _tryLaunch(sms)) return;

    Get.snackbar(
      'support'.tr,
      '${'support_launch_err'.tr} $target',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  static Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
