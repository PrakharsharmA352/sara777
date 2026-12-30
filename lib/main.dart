import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'app/routes.dart';
import 'app/theme.dart';
import 'app/translations.dart';
import 'controllers/app_session.dart';
import 'controllers/language_controller.dart';

// void main() => runApp(const GameZoneApp());
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(const GameZoneApp());
}
class GameZoneApp extends StatelessWidget {
  const GameZoneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Sara777',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      translations: AppTranslations(),
      locale: const Locale('en', 'US'),
      fallbackLocale: const Locale('en', 'US'),
      initialBinding: BindingsBuilder(() {
        Get.put(LanguageController(), permanent: true);
        Get.put(AppSession(), permanent: true);
      }),
      initialRoute: Routes.splash,
      getPages: AppPages.pages,
    );
  }
}
