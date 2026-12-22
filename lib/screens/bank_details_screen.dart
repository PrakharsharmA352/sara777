import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';

/// "Bank" screen wired to GET/PUT /api/v1/wallet/bank-details.
class BankDetailsScreen extends StatefulWidget {
  const BankDetailsScreen({super.key});

  @override
  State<BankDetailsScreen> createState() => _BankDetailsScreenState();
}

class _BankDetailsScreenState extends State<BankDetailsScreen> {
  final _bankName = TextEditingController();
  final _holder = TextEditingController();
  final _accNo = TextEditingController();
  final _confirmAccNo = TextEditingController();
  final _ifsc = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    try {
      final data = await Get.find<AppSession>().api.get('/wallet/bank-details');
      if (data is Map && mounted) {
        _bankName.text = (data['bank_name'] as String?) ?? '';
        _holder.text = (data['holder_name'] as String?) ?? '';
        _accNo.text = (data['account_number'] as String?) ?? '';
        _confirmAccNo.text = _accNo.text;
        _ifsc.text = (data['ifsc_code'] as String?) ?? '';
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    for (final c in [_bankName, _holder, _accNo, _confirmAccNo, _ifsc]) {
      c.dispose();
    }
    super.dispose();
  }

  void _error(String msg) =>
      Get.snackbar('error'.tr, msg, snackPosition: SnackPosition.BOTTOM);

  Future<void> _submit() async {
    if (_bankName.text.trim().isEmpty) return _error('err_bank_name'.tr);
    if (_holder.text.trim().isEmpty) return _error('err_holder_name'.tr);
    if (_accNo.text.trim().length < 6) return _error('err_acc_no'.tr);
    if (_accNo.text.trim() != _confirmAccNo.text.trim()) {
      return _error('err_acc_mismatch'.tr);
    }
    if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(_ifsc.text.trim())) {
      return _error('err_ifsc'.tr);
    }

    setState(() => _submitting = true);
    try {
      await Get.find<AppSession>().api.put('/wallet/bank-details', {
        'bank_name': _bankName.text.trim(),
        'holder_name': _holder.text.trim(),
        'account_number': _accNo.text.trim(),
        'ifsc_code': _ifsc.text.trim(),
      });
      if (mounted) {
        Get.back();
        Get.snackbar('bank'.tr, 'Bank details saved', snackPosition: SnackPosition.BOTTOM);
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
          title: Text('bank'.tr,
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500)),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(21, 28, 21, 24),
          child: Column(children: [
            _BankField(label: 'bank_name'.tr, controller: _bankName, autofocus: true,
                textCapitalization: TextCapitalization.words),
            _BankField(label: 'account_holder_name'.tr, controller: _holder,
                textCapitalization: TextCapitalization.words),
            _BankField(
              label: 'account_number'.tr,
              controller: _accNo,
              keyboardType: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            _BankField(
              label: 'confirm_account_number'.tr,
              controller: _confirmAccNo,
              keyboardType: TextInputType.number,
              formatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            _BankField(
              label: 'ifsc_code'.tr,
              controller: _ifsc,
              textCapitalization: TextCapitalization.characters,
              formatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                UpperCaseTextFormatter(),
                LengthLimitingTextInputFormatter(11),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D0D0D),
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text('submit'.tr,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 1.2)),
              ),
            ),
          ]),
          ),
        ),
      ),
    );
  }
}

/// One row: grey triangle icon + label + value, with a bottom line
/// that turns black when focused (grey otherwise).
class _BankField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;
  final TextCapitalization textCapitalization;
  final bool autofocus;

  const _BankField({
    required this.label,
    required this.controller,
    this.keyboardType,
    this.formatters,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
  });

  @override
  State<_BankField> createState() => _BankFieldState();
}

class _BankFieldState extends State<_BankField> {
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
        margin: const EdgeInsets.only(bottom: 22),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: _focus.hasFocus ? Colors.black : const Color(0xFF8E8E8E),
              width: 2,
            ),
          ),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          const Icon(Icons.play_arrow_rounded, color: Color(0xFF616161), size: 30),
          const SizedBox(width: 18),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              autofocus: widget.autofocus,
              keyboardType: widget.keyboardType,
              inputFormatters: widget.formatters,
              textCapitalization: widget.textCapitalization,
              cursorColor: Colors.black,
              style: const TextStyle(fontSize: 20, color: Colors.black),
              decoration: InputDecoration(
                labelText: widget.label,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                labelStyle: const TextStyle(
                    fontSize: 15, color: Colors.black87, letterSpacing: .3),
                floatingLabelStyle: const TextStyle(
                    fontSize: 15, color: Colors.black87, letterSpacing: .3),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.fromLTRB(0, 10, 0, 8),
                isDense: true,
              ),
            ),
          ),
        ]),
      );
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) =>
      next.copyWith(text: next.text.toUpperCase());
}
