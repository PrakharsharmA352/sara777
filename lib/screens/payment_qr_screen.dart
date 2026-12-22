import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';

/// UPI / QR Payment checkout screen wired to POST /api/v1/wallet/deposit-request.
class PaymentQrScreen extends StatefulWidget {
  const PaymentQrScreen({super.key});

  @override
  State<PaymentQrScreen> createState() => _PaymentQrScreenState();
}

class _PaymentQrScreenState extends State<PaymentQrScreen> {
  final _utrCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _utrCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitDeposit(String method, int amount) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final session = Get.find<AppSession>();
      await session.api.post('/wallet/deposit-request', {
        'amount': amount,
        'method': method,
        if (_utrCtrl.text.trim().isNotEmpty) 'txn_ref': _utrCtrl.text.trim(),
      });
      if (mounted) {
        Get.back();
        Get.snackbar(
          'payment'.tr,
          'Deposit request of ₹$amount submitted for approval',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } on ApiException catch (e) {
      Get.snackbar('error'.tr, e.message, snackPosition: SnackPosition.BOTTOM);
    } catch (_) {
      Get.snackbar('error'.tr, 'Server unreachable', snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = Get.find<AppSession>();
    final amount = (Get.arguments as int?) ?? session.minDeposit;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Color(0xFF1750E1),
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: const Color(0xFF1750E1),
          foregroundColor: Colors.white,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: Get.back,
          ),
          title: Text(
            'payment'.tr,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              children: [
                Text(
                  'amount_payable'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF4A4A4A)),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹ $amount',
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF1750E0)),
                ),
                const SizedBox(height: 14),
                Text(
                  'scan_code_to_pay'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF4A4A4A)),
                ),
                const SizedBox(height: 12),
                Container(
                  width: 220,
                  height: 220,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFD6E0F5), width: 1.5),
                    boxShadow: const [
                      BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 3)),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/upi_qr.jpg',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 14),
                Obx(() {
                  final upi = session.upiId;
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: upi));
                      Get.snackbar('payment'.tr, 'UPI ID copied: $upi', snackPosition: SnackPosition.BOTTOM);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD6E0F5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: SelectableText(
                              'UPI ID: $upi',
                              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.black87),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.copy_rounded, size: 18, color: Color(0xFF1750E1)),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 18),
                TextField(
                  controller: _utrCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Enter UTR / Transaction ID (Optional)',
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'choose_payment_method'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF4A4A4A)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _UpiMethodCard(
                        asset: 'assets/images/googlepay.png',
                        label: 'google_pay'.tr,
                        onTap: () => _submitDeposit('gpay', amount),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _UpiMethodCard(
                        asset: 'assets/images/paytm.png',
                        label: 'paytm'.tr,
                        onTap: () => _submitDeposit('paytm', amount),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _UpiMethodCard(
                  asset: 'assets/images/phonpe.png',
                  label: 'phonepe'.tr,
                  onTap: () => _submitDeposit('phonepe', amount),
                ),
                if (_submitting) ...[
                  const SizedBox(height: 18),
                  const CircularProgressIndicator(color: Color(0xFF1750E1)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpiMethodCard extends StatelessWidget {
  final String asset;
  final String label;
  final VoidCallback onTap;

  const _UpiMethodCard({
    required this.asset,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Image.asset(asset, width: 28, height: 28, fit: BoxFit.contain),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: Colors.black),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.black54),
            ],
          ),
        ),
      ),
    );
  }
}
