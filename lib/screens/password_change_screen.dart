import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';

/// "Password Change" screen wired to POST /api/v1/auth/change-password.
class PasswordChangeScreen extends StatefulWidget {
  const PasswordChangeScreen({super.key});

  @override
  State<PasswordChangeScreen> createState() => _PasswordChangeScreenState();
}

class _PasswordChangeScreenState extends State<PasswordChangeScreen> {
  final _newPass = TextEditingController();
  final _confirmPass = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _newPass.dispose();
    _confirmPass.dispose();
    super.dispose();
  }

  void _error(String msg) =>
      Get.snackbar('error'.tr, msg, snackPosition: SnackPosition.BOTTOM);

  Future<void> _submit() async {
    final p1 = _newPass.text.trim();
    final p2 = _confirmPass.text.trim();
    if (p1.length < 4) return _error('err_new_password'.tr);
    if (p1 != p2) return _error('err_password_mismatch'.tr);

    setState(() => _submitting = true);
    try {
      await Get.find<AppSession>().api.post('/auth/change-password', {
        'new_password': p1,
        'confirm_password': p2,
      });
      if (mounted) {
        Get.back();
        Get.snackbar('password_change'.tr, 'Password updated successfully',
            snackPosition: SnackPosition.BOTTOM);
      }
    } on ApiException catch (e) {
      _error(e.message);
    } catch (_) {
      _error('Server unreachable');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
            'password_change'.tr,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 36, 20, 24),
            child: Column(
              children: [
                _PasswordLineField(
                  hint: 'new_password'.tr,
                  controller: _newPass,
                  autofocus: true,
                ),
                const SizedBox(height: 18),
                _PasswordLineField(
                  hint: 'confirm_password'.tr,
                  controller: _confirmPass,
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0D0D0D),
                      foregroundColor: Colors.white,
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(
                            'submit'.tr,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordLineField extends StatefulWidget {
  final String hint;
  final TextEditingController controller;
  final bool autofocus;

  const _PasswordLineField({
    required this.hint,
    required this.controller,
    this.autofocus = false,
  });

  @override
  State<_PasswordLineField> createState() => _PasswordLineFieldState();
}

class _PasswordLineFieldState extends State<_PasswordLineField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: _focus.hasFocus ? Colors.black : const Color(0xFF8E8E8E),
              width: 2,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Icon(
                Icons.play_arrow_rounded,
                color: Color(0xFF616161),
                size: 28,
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                autofocus: widget.autofocus,
                obscureText: true,
                cursorColor: Colors.black,
                style: const TextStyle(fontSize: 17, color: Colors.black),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: const TextStyle(
                    fontSize: 17,
                    color: AppColors.primaryDeep,
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      );
}
