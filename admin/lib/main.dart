import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'screens/admin_login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/admin_api.dart';
import 'theme/app_theme.dart';
import 'widgets/app_zoom.dart';

void main() {
  runApp(const Sara777AdminApp());
}

class Sara777AdminApp extends StatefulWidget {
  const Sara777AdminApp({super.key});

  @override
  State<Sara777AdminApp> createState() => _Sara777AdminAppState();
}

class _Sara777AdminAppState extends State<Sara777AdminApp> {
  bool _ready = false;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    AdminApi.instance.onUnauthorized = () {
      if (mounted) setState(() => _loggedIn = false);
    };
    _restore();
  }

  Future<void> _restore() async {
    final ok = await AdminApi.instance.restoreSession();
    if (mounted) {
      setState(() {
        _loggedIn = ok;
        _ready = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dashboard - Sara777',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // Lets wide tables be dragged sideways with a mouse as well as touch.
      // Clamping, so a zoomed view can be told when a page has reached its end.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
        physics: const ClampingScrollPhysics(),
      ),
      builder: (context, child) => PinchZoom(child: child!),
      home: !_ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _loggedIn
              ? const DashboardScreen()
              : AdminLoginScreen(onSuccess: () => setState(() => _loggedIn = true)),
    );
  }
}
