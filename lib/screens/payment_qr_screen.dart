import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';

/// UPI / QR Payment checkout screen wired to real installed UPI apps
/// and POST /api/v1/wallet/deposit-request (manual UTR verification).
class PaymentQrScreen extends StatefulWidget {
  const PaymentQrScreen({super.key});

  @override
  State<PaymentQrScreen> createState() => _PaymentQrScreenState();
}

class _InstalledUpiApp {
  final String method;
  final String label;
  final String asset;
  final String scheme;

  const _InstalledUpiApp({
    required this.method,
    required this.label,
    required this.asset,
    required this.scheme,
  });
}

class _PaymentQrScreenState extends State<PaymentQrScreen> {
  final _utrCtrl = TextEditingController();
  bool _submitting = false;
  bool _checkingApps = true;
  bool _anyUpiAvailable = false;
  String _selectedMethod = 'upi_auto';
  bool _upiLaunched = false;
  List<_InstalledUpiApp> _availableApps = [];

  static const _candidates = <_InstalledUpiApp>[
    _InstalledUpiApp(
      method: 'gpay',
      label: 'google_pay',
      asset: 'assets/images/googlepay.png',
      scheme: 'tez://upi/pay',
    ),
    _InstalledUpiApp(
      method: 'phonepe',
      label: 'phonepe',
      asset: 'assets/images/phonpe.png',
      scheme: 'phonepe://pay',
    ),
    _InstalledUpiApp(
      method: 'paytm',
      label: 'paytm',
      asset: 'assets/images/paytm.png',
      scheme: 'paytmmp://pay',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _detectInstalledUpiApps();
  }

  @override
  void dispose() {
    _utrCtrl.dispose();
    super.dispose();
  }

  Future<void> _detectInstalledUpiApps() async {
    final found = <_InstalledUpiApp>[];
    for (final app in _candidates) {
      try {
        final uri = Uri.parse(app.scheme);
        if (await canLaunchUrl(uri)) {
          found.add(app);
        }
      } catch (_) {}
    }

    bool anyUpi = false;
    try {
      anyUpi = await canLaunchUrl(Uri.parse('upi://pay'));
    } catch (_) {}

    if (mounted) {
      setState(() {
        _availableApps = found;
        _anyUpiAvailable = anyUpi;
        _checkingApps = false;
      });
    }
  }

  Uri _buildUpiUri(String schemeBase, String upiId, int amount) {
    final query = {
      'pa': upiId,
      'pn': 'Sara777',
      'am': amount.toStringAsFixed(2),
      'cu': 'INR',
      'tn': 'Sara777 Add Funds',
    };
    final base = Uri.parse(schemeBase);
    return base.replace(queryParameters: query);
  }

  Future<void> _launchUpiApp({
    required String method,
    required String schemeBase,
    required String upiId,
    required int amount,
  }) async {
    setState(() => _selectedMethod = method);
    final uri = _buildUpiUri(schemeBase, upiId, amount);
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (ok && mounted) {
        setState(() => _upiLaunched = true);
        Get.snackbar(
          'payment'.tr,
          'Complete payment in your UPI app, then enter UTR / Transaction ID below to submit.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 4),
        );
      } else {
        Get.snackbar(
          'error'.tr,
          'Could not open selected UPI app. Please scan QR & enter UTR below.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (_) {
      Get.snackbar(
        'error'.tr,
        'Unable to launch UPI app. Please scan QR & enter UTR below.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> _submitDeposit(int amount) async {
    if (_submitting) return;
    final utr = _utrCtrl.text.trim();
    if (utr.length < 6) {
      Get.snackbar(
        'error'.tr,
        'Please enter a valid UTR / Transaction ID (min 6 characters) after completing payment.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final session = Get.find<AppSession>();
      final data = await session.api.post('/wallet/deposit-request', {
        'amount': amount,
        'method': _selectedMethod,
        'txn_ref': utr,
      });
      final added = data is Map && data['status'] == 'approved';
      if (added) await session.refreshProfile();
      if (mounted) {
        Get.back();
        Get.snackbar(
          'payment'.tr,
          added
              ? '₹$amount added to your wallet (UTR: $utr).'
              : 'Deposit request of ₹$amount submitted (UTR: $utr). Balance will be added once payment is verified.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 4),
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
                const SizedBox(height: 20),
                Text(
                  'choose_payment_method'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF4A4A4A)),
                ),
                const SizedBox(height: 14),
                if (_checkingApps)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1750E1)),
                  )
                else if (_availableApps.isEmpty && !_anyUpiAvailable)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFFE082)),
                    ),
                    child: const Text(
                      'No UPI app detected on this device. Please scan the QR code above using any UPI app and enter the UTR number below.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: Color(0xFF6D4C00)),
                    ),
                  )
                else ...[
                  for (final app in _availableApps) ...[
                    _UpiMethodCard(
                      asset: app.asset,
                      label: app.label.tr,
                      onTap: () => _launchUpiApp(
                        method: app.method,
                        schemeBase: app.scheme,
                        upiId: session.upiId,
                        amount: amount,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_anyUpiAvailable)
                    OutlinedButton.icon(
                      onPressed: () => _launchUpiApp(
                        method: 'upi_auto',
                        schemeBase: 'upi://pay',
                        upiId: session.upiId,
                        amount: amount,
                      ),
                      icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                      label: const Text('Open Any UPI App'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 46),
                        foregroundColor: const Color(0xFF1750E1),
                        side: const BorderSide(color: Color(0xFF1750E1)),
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                TextField(
                  controller: _utrCtrl,
                  decoration: InputDecoration(
                    labelText: 'UTR / Transaction ID *',
                    hintText: _upiLaunched
                        ? 'Enter 12-digit UTR from payment receipt'
                        : 'Enter UTR / Transaction ID after paying',
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : () => _submitDeposit(amount),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1750E1),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text(
                            'Submit Payment Reference (UTR)',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Note: Enter the correct UTR / Transaction ID of your payment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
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
