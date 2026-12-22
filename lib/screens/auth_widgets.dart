import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';

import '../app/support_helper.dart';
import '../app/theme.dart';
import 'auth_art.dart';

const _orangeStatusBar = SystemUiOverlayStyle(
  statusBarColor: AppColors.primary,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Orange page with a white sheet that has a big rounded top (login / register).
class AuthScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const AuthScaffold({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _orangeStatusBar,
        child: Scaffold(
          backgroundColor: AppColors.primary,
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              const SizedBox(height: 74),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(40), topRight: Radius.circular(40)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(23, 40, 23, 24),
                      child: Column(children: [
                        const LockFormArt(size: 112),
                        const SizedBox(height: 12),
                        Text(title.toUpperCase(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.black)),
                        const SizedBox(height: 24),
                        ...children,
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// Grey filled rounded text field.
class FilledField extends StatefulWidget {
  final String hint;
  final TextEditingController? controller;
  final bool password;
  final TextInputType? keyboard;
  const FilledField({
    super.key,
    required this.hint,
    this.controller,
    this.password = false,
    this.keyboard,
  });

  @override
  State<FilledField> createState() => _FilledFieldState();
}

class _FilledFieldState extends State<FilledField> {
  late bool _hidden = widget.password;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SizedBox(
          height: 47,
          child: TextFormField(
            controller: widget.controller,
            obscureText: _hidden,
            keyboardType: widget.keyboard,
            style: const TextStyle(fontSize: 15, color: Color(0xFF222222)),
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: const TextStyle(fontSize: 15, color: Color(0xFF6E6E6E)),
              filled: true,
              fillColor: AppColors.field,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.2)),
              suffixIcon: widget.password
                  ? IconButton(
                      icon: Icon(_hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: const Color(0xFF8A8A8A)),
                      onPressed: () => setState(() => _hidden = !_hidden),
                    )
                  : null,
            ),
          ),
        ),
      );
}

/// Orange rounded button with soft shadow.
class OrangeButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final double? width;
  final double radius;
  final bool upper;
  final double letterSpacing;
  final double fontSize;
  const OrangeButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.width,
    this.radius = 12,
    this.upper = false,
    this.letterSpacing = 0.5,
    this.fontSize = 15,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: width ?? double.infinity,
        height: 47,
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 3))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: loading ? null : onPressed,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(upper ? label.toUpperCase() : label,
                      style: TextStyle(color: Colors.white, fontSize: fontSize, fontWeight: FontWeight.w500, letterSpacing: letterSpacing)),
            ),
          ),
        ),
      );
}

/// Round WhatsApp support button. [green] = green circle + white glyph, else white circle + black glyph.
class WhatsappCircle extends StatelessWidget {
  final bool green;
  const WhatsappCircle({super.key, this.green = true});

  @override
  Widget build(BuildContext context) {
    final size = green ? 38.0 : 56.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: green ? AppColors.whatsapp : Colors.white,
        border: green ? Border.all(color: const Color(0xFF3DB83A), width: 2.5) : null,
        boxShadow: green ? null : const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => SupportHelper.openSupportMessage(),
          child: Center(child: FaIcon(FontAwesomeIcons.whatsapp, size: green ? 20 : 34, color: green ? Colors.white : Colors.black)),
        ),
      ),
    );
  }
}

/// Orange status bar + rounded light sheet with an orange-bar heading (phone screen).
class PhoneSheetScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  const PhoneSheetScaffold({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _orangeStatusBar,
        child: Scaffold(
          backgroundColor: AppColors.primary,
          body: SafeArea(
            bottom: false,
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  child: Column(children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                      child: Row(children: [
                        Container(
                          width: 12,
                          height: 47,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(3),
                            boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(0, 1))],
                          ),
                        ),
                        const SizedBox(width: 19),
                        Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.black))),
                      ]),
                    ),
                    child,
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Phone-number card: pill field, CONTINUE button, divider and WhatsApp circle.
class PhoneCard extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onContinue;
  const PhoneCard({super.key, required this.controller, required this.onContinue});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 9),
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 4))],
        ),
        child: Column(children: [
          Container(
            height: 51,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              border: Border.all(color: const Color(0xFF666666), width: 1.6),
            ),
            child: Row(children: [
              const Icon(Icons.smartphone_outlined, size: 28, color: Color(0xFF666666)),
              const SizedBox(width: 24),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  style: const TextStyle(fontSize: 14, color: Colors.black),
                  decoration: InputDecoration(
                    hintText: 'enter_phone_hint'.tr,
                    hintStyle: const TextStyle(fontSize: 14, color: Colors.black),
                    border: InputBorder.none,
                    isCollapsed: true,
                    filled: false,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 28),
          OrangeButton(label: 'continue'.tr, onPressed: onContinue, width: 200, radius: 30, upper: true, fontSize: 15),
          const SizedBox(height: 40),
          const Divider(height: 1, thickness: 1, color: Color(0xFFBDBDBD)),
          const SizedBox(height: 18),
          const WhatsappCircle(green: false),
        ]),
      );
}

/// Helper so screens can show the phone art with the right spacing.
class PhoneArtBlock extends StatelessWidget {
  const PhoneArtBlock({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 28, bottom: 22),
        child: PhoneGridArt(height: 160),
      );
}
