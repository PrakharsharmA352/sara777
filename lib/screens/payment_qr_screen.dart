import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';
import '../controllers/app_session.dart';
import '../services/api_service.dart';
import '../services/upi_service.dart';

/// UPI / QR Payment checkout screen wired to real installed UPI apps
/// and POST /api/v1/wallet/deposit-request. On Android the UPI app hands back the UTR itself.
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
  final String package;

  const _InstalledUpiApp({
    required this.method,
    required this.label,
    required this.asset,
    required this.scheme,
    required this.package,
  });
}

class _PaymentQrScreenState extends State<PaymentQrScreen> {
  final _utrCtrl = TextEditingController();
  bool _submitting = false;
  bool _checkingApps = true;
  bool _anyUpiAvailable = false;
  String _selectedMethod = 'upi_auto';
  bool _paying = false;
  AppLifecycleListener? _resume;
  List<_InstalledUpiApp> _availableApps = [];

  static const _candidates = <_InstalledUpiApp>[
    _InstalledUpiApp(
      method: 'gpay',
      label: 'google_pay',
      asset: 'assets/images/googlepay.png',
      scheme: 'tez://upi/pay',
      package: 'com.google.android.apps.nbu.paisa.user',
    ),
    _InstalledUpiApp(
      method: 'phonepe',
      label: 'phonepe',
      asset: 'assets/images/phonpe.png',
      scheme: 'phonepe://pay',
      package: 'com.phonepe.app',
    ),
    _InstalledUpiApp(
      method: 'paytm',
      label: 'paytm',
      asset: 'assets/images/paytm.png',
      scheme: 'paytmmp://pay',
      package: 'net.one97.paytm',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _detectInstalledUpiApps();
  }

  @override
  void dispose() {
    _resume?.dispose();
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
    // Written out by hand: some UPI apps do not read "+" as a space or "%40" as "@".
    final note = Uri.encodeComponent('Sara777 Add Funds');
    return Uri.parse('$schemeBase?pa=$upiId&pn=Sara777&am=$amount.00&cu=INR&tn=$note');
  }

  Future<void> _launchUpiApp({
    required String method,
    required String schemeBase,
    required String upiId,
    required int amount,
    String? package,
  }) async {
    if (_paying || _submitting) return;
    setState(() {
      _selectedMethod = method;
      _paying = true;
    });
    UpiResult? result;
    var opened = false;
    try {
      if (UpiService.supported) {
        try {
          result = await UpiService.pay(_buildUpiUri('upi://pay', upiId, amount), package: package);
          opened = true;
        } on PlatformException catch (_) {
          // Falls back to a plain link, which gives no answer.
        } on MissingPluginException catch (_) {}
      }
      if (!opened) {
        final back = _nextResume();
        opened = await launchUrl(_buildUpiUri(schemeBase, upiId, amount), mode: LaunchMode.externalApplication);
        if (opened) await back;
      }
    } catch (_) {
      opened = false;
    } finally {
      _resume?.dispose();
      _resume = null;
      if (mounted) setState(() => _paying = false);
    }
    if (!mounted) return;
    if (!opened) {
      Get.snackbar(
        'error'.tr,
        'Unable to open the UPI app. Please scan the QR & enter the UTR below.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    final reference = result?.reference;
    if (reference != null) _utrCtrl.text = reference;
    if (result != null && result.success && reference != null) {
      await _submitDeposit(amount);
    } else {
      await _askPaid(amount);
    }
  }

  /// Completes when the player comes back to this app.
  Future<void> _nextResume() {
    final done = Completer<void>();
    var left = false;
    _resume = AppLifecycleListener(
      onInactive: () => left = true,
      onResume: () {
        if (left && !done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  /// The UPI app gave no clear answer. Without this a payment would leave no trace on the server.
  Future<void> _askPaid(int amount) async {
    final choice = await Get.dialog<String>(
      AlertDialog(
        title: Text('Did you pay ₹$amount?'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Enter the 12-digit UTR from your UPI app and the money is added to your wallet right away.'),
            const SizedBox(height: 14),
            TextField(
              controller: _utrCtrl,
              decoration: const InputDecoration(labelText: 'UTR / Transaction ID'),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(result: 'utr'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1750E1),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Add to wallet'),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Get.back(result: 'no_utr'),
                child: const Text('I paid, but I do not have the UTR', textAlign: TextAlign.center),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Get.back(result: 'unpaid'),
                child: const Text('I did not pay', style: TextStyle(color: Colors.black54)),
              ),
            ),
          ]),
        ),
      ),
      barrierDismissible: false,
    );
    if (!mounted) return;
    if (choice == 'utr') await _submitDeposit(amount);
    if (choice == 'no_utr') await _submitDeposit(amount, withoutUtr: true);
  }

  Future<void> _submitDeposit(int amount, {bool withoutUtr = false}) async {
    if (_submitting) return;
    final utr = withoutUtr ? '' : _utrCtrl.text.replaceAll(RegExp(r'\s'), '');
    if (!withoutUtr && utr.length < 6) {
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
        if (!withoutUtr) 'txn_ref': utr,
      });
      final added = data is Map && data['status'] == 'approved';
      if (added) await session.refreshProfile();
      if (mounted) {
        Get.back();
        Get.snackbar(
          'payment'.tr,
          added
              ? '₹$amount added to your wallet (UTR: $utr).'
              : 'Deposit request of ₹$amount sent. The balance is added once the payment is verified.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 4),
        );
      }
    } on ApiException catch (e) {
      Get.snackbar('error'.tr, e.message, snackPosition: SnackPosition.BOTTOM);
    } catch (_) {
      Get.snackbar(
        'error'.tr,
        'Server unreachable. Please press Submit again.',
        snackPosition: SnackPosition.BOTTOM,
      );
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
                        package: app.package,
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
                  decoration: const InputDecoration(
                    labelText: 'UTR / Transaction ID *',
                    hintText: 'Enter 12-digit UTR after paying',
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
                TextButton(
                  onPressed: _submitting ? null : () => _askPaid(amount),
                  child: const Text('I paid, but I do not have the UTR'),
                ),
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
