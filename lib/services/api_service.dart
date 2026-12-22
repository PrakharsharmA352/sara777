import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int statusCode;
  const ApiException(this.message, [this.statusCode = 0]);

  @override
  String toString() => message;
}

/// Shared HTTP client for Sara777 REST API (defaults to localhost; pass
/// `--dart-define=API_BASE_URL=https://sara777.work/api/v1` for production).
class ApiService {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb) return 'http://127.0.0.1:8080/api/v1';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://192.168.43.227:8080/api/v1';
    }
    return 'http://127.0.0.1:8080/api/v1';
  }
  static const Duration _timeout = Duration(seconds: 20);

  String? token;

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final clean = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$clean').replace(queryParameters: query);
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final res = await http.get(_uri(path, query), headers: _headers()).timeout(_timeout);
    return _parse(res);
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .post(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
        .timeout(_timeout);
    return _parse(res);
  }

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .put(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
        .timeout(_timeout);
    return _parse(res);
  }

  dynamic _parse(http.Response res) {
    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(res.body);
      if (raw is! Map<String, dynamic>) {
        throw ApiException('Unexpected server response', res.statusCode);
      }
      decoded = raw;
    } catch (_) {
      throw ApiException('Server error (${res.statusCode})', res.statusCode);
    }

    final ok = decoded['success'] == true && res.statusCode >= 200 && res.statusCode < 300;
    if (!ok) {
      final msg = (decoded['message'] as String?) ?? 'Request failed (${res.statusCode})';
      throw ApiException(msg, res.statusCode);
    }
    return decoded['data'];
  }
}
