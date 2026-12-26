import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';

/// "Withdraw Points" screen wired to POST /api/v1/wallet/withdraw-request.
class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _amount = TextEditingController();
  bool _submitting = false;

  static const _methods = ['Google Pay', 'Phonepe', 'Paytm', 'Bank'];
  String _selected = 'Bank';

  String _methodLabel(String m) {
    switch (m) {
      case 'Google Pay':
        return 'google_pay'.tr;
      case 'Phonepe':
        return 'phonepe'.tr;
      case 'Paytm':
        return 'paytm'.tr;
      default:
        return 'bank'.tr;
    }
  }

  String _apiMethod(String m) {
    switch (m) {
      case 'Google Pay':
        return 'gpay';
      case 'Phonepe':
        return 'phonepe';
      case 'Paytm':
        return 'paytm';
      default:
        return 'bank';
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _error(String msg) =>
      Get.snackbar('error'.tr, msg, snackPosition: SnackPosition.BOTTOM);

  Future<void> _submit() async {
    if (_submitting) return;
    final session = Get.find<AppSession>();
    final minWithdraw = session.minWithdraw;
    final v = int.tryParse(_amount.text.trim()) ?? 0;
    if (v < minWithdraw) return _error('Minimum withdrawal is ₹$minWithdraw');
    if (v > session.walletBalance.value) return _error('insufficient_balance'.tr);

    setState(() => _submitting = true);
    try {
      final data = await session.api.post('/wallet/withdraw-request', {
        'amount': v,
        'method': _apiMethod(_selected),
      });
      if (data is Map && data['wallet_balance'] != null) {
        session.updateBalance(
          double.tryParse('${data['wallet_balance']}') ?? session.walletBalance.value,
        );
      } else {
        await session.refreshProfile();
      }
      _amount.clear();
      Get.snackbar('withdraw_points'.tr, 'Withdrawal request submitted',
          snackPosition: SnackPosition.BOTTOM);
    } on ApiException catch (e) {
      _error(e.message);
    } catch (_) {
      _error('Server unreachable');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _logo(String m) {
    switch (m) {
      case 'Google Pay':
        return Image.asset('assets/images/googlepay.png', width: 32, height: 32, fit: BoxFit.contain);
      case 'Phonepe':
        return Image.asset('assets/images/phonpe.png', width: 30, height: 30, fit: BoxFit.contain);
      case 'Paytm':
        return Image.asset('assets/images/paytm.png', width: 34, height: 34, fit: BoxFit.contain);
      default:
        return const Icon(Icons.account_balance_rounded, color: Color(0xFFB8913A), size: 30);
    }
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
          title: Text('withdraw_points'.tr,
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500)),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(21, 21, 21, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // scrolling notice banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10)),
               // border: Border.all(color: Colors.black, width: 1),
              ),
              child: Column(children: [
                SizedBox(
                  height: 44,
                  child: Obx(() => _Marquee(
                        text: session.withdrawMarquee,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                      )),
                ),
                const SizedBox(height: 14),
                Text('fund_query'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 38),
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Text('add_bank_first'.tr,
                  style: const TextStyle(
                      color: Color(0xFF2B0A0A), fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 5,),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.primary, width: 2.5),
              ),
              child: Row(children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: Stack(clipBehavior: Clip.none, children: [
                    const Icon(Icons.account_balance_wallet_rounded,
                        color: AppColors.primary, size: 40),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: const Icon(Icons.add, color: Colors.white, size: 13),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(width: 15),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Obx(() => Text('₹ ${session.formatBalance()}',
                      style: const TextStyle(
                          color: AppColors.primaryDeep, fontSize: 22, fontWeight: FontWeight.w700))),
                  //const SizedBox(height: 4),
                  Text('total_wallet_balance'.tr,
                      style: const TextStyle(color: Color(0xFF757575), fontSize: 17)),
                ]),
              ]),
            ),
            const SizedBox(height: 35),
            // amount field
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(fontSize: 17),
              decoration: InputDecoration(
                hintText: 'withdraw_points'.tr,
                hintStyle: const TextStyle(color: AppColors.primary, fontSize: 17),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                border: _box(const Color(0xFF8E8E8E)),
                enabledBorder: _box(const Color(0xFF8E8E8E)),
                focusedBorder: _box(AppColors.primary),
              ),
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.only(left: 7),
              child: Text('select_method'.tr,
                  style: const TextStyle(
                      fontFamily: 'serif',
                      color: Color(0xFF8A6D0B),
                      fontSize: 20)),
            ),
            const SizedBox(height: 12),
            for (final m in _methods)
              InkWell(
                onTap: () => setState(() => _selected = m),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(7, 18, 7, 18),
                  child: Row(children: [
                    SizedBox(width: 38, child: Align(alignment: Alignment.centerLeft, child: _logo(m))),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(_methodLabel(m),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                    _RadioDot(selected: _selected == m),
                  ]),
                ),
              ),
            const SizedBox(height: 14),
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

  static OutlineInputBorder _box(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(3),
        borderSide: BorderSide(color: c, width: 2.2),
      );
}

class _RadioDot extends StatelessWidget {
  final bool selected;
  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) => Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFF616161),
            width: 2.5,
          ),
        ),
        child: selected
            ? Center(
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                      color: AppColors.primary, shape: BoxShape.circle),
                ),
              )
            : null,
      );
}

/// Simple endlessly scrolling (right-to-left) text, no package needed.
class _Marquee extends StatefulWidget {
  final String text;
  final TextStyle style;
  const _Marquee({required this.text, required this.style});

  @override
  State<_Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<_Marquee> {
  final _controller = ScrollController();
  bool _running = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loop());
  }

  Future<void> _loop() async {
    while (_running && mounted) {
      if (!_controller.hasClients) {
        await Future.delayed(const Duration(milliseconds: 100));
        continue;
      }
      final max = _controller.position.maxScrollExtent;
      if (max <= 0) {
        await Future.delayed(const Duration(milliseconds: 300));
        continue;
      }
      _controller.jumpTo(0);
      await _controller.animateTo(
        max,
        duration: Duration(milliseconds: (max * 12).round()),
        curve: Curves.linear,
      );
    }
  }

  @override
  void dispose() {
    _running = false;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(children: [
            const SizedBox(width: 300), // text starts off-screen on the right
            Text(widget.text, style: widget.style, maxLines: 1, softWrap: false),
            const SizedBox(width: 40),
          ]),
        ),
      );
}
