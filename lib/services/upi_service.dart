import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What a UPI app reports after a payment.
class UpiResult {
  final bool success;

  /// The 12-digit UTR, or the UPI transaction ID when the app sends no UTR. Null when it sends neither.
  final String? reference;

  const UpiResult({required this.success, this.reference});

  /// Reads `txnId=..&responseCode=00&Status=SUCCESS&ApprovalRefNo=..`; the letter case differs between UPI apps.
  factory UpiResult.parse(String? response) {
    final fields = <String, String>{};
    for (final part in (response ?? '').split('&')) {
      final at = part.indexOf('=');
      if (at > 0) fields[part.substring(0, at).trim().toLowerCase()] = part.substring(at + 1).trim();
    }
    String? reference;
    for (final key in ['approvalrefno', 'txnid']) {
      final value = fields[key] ?? '';
      final usable = RegExp(r'^[A-Za-z0-9]{6,40}$').hasMatch(value) && RegExp(r'\d').hasMatch(value);
      if (usable) {
        reference = value;
        break;
      }
    }
    return UpiResult(success: fields['status']?.toLowerCase() == 'success', reference: reference);
  }
}

/// Opens a UPI app on Android and waits for its answer (MainActivity.kt does the other half).
class UpiService {
  static const _channel = MethodChannel('sara777/upi');

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// [package] picks one app; null lets the player choose. Throws when no such app can be opened.
  static Future<UpiResult> pay(Uri uri, {String? package}) async {
    final response = await _channel.invokeMethod<String>('pay', {'uri': '$uri', 'package': package});
    return UpiResult.parse(response);
  }
}
