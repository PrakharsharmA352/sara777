import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AdminApiException implements Exception {
  final String message;
  final int statusCode;
  const AdminApiException(this.message, [this.statusCode = 0]);

  @override
  String toString() => message;
}

/// Shared HTTP client for Sara777 Admin Console (defaults to live https://sara777.work/api/v1;
/// pass `--dart-define=API_BASE_URL=http://127.0.0.1:8080/api/v1` for local dev).
class AdminApi {
  AdminApi._();
  static final AdminApi instance = AdminApi._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get baseUrl => _envBaseUrl.isNotEmpty ? _envBaseUrl : 'https://sara777.work/api/v1';
  static const _kToken = 'sara777_admin_token';
  static const _kAdminName = 'sara777_admin_name';

  String? token;
  String adminName = 'ADMIN';
  void Function()? onUnauthorized;

  Future<bool> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kToken);
    if (saved == null || saved.isEmpty) return false;
    token = saved;
    adminName = prefs.getString(_kAdminName) ?? 'ADMIN';
    return true;
  }

  Future<void> saveSession(String jwt, Map<String, dynamic> admin) async {
    token = jwt;
    adminName = (admin['name'] as String?) ?? 'ADMIN';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, jwt);
    await prefs.setString(_kAdminName, adminName);
  }

  Future<void> logout() async {
    token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kAdminName);
    onUnauthorized?.call();
  }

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
    final res = await http.get(_uri(path, query), headers: _headers()).timeout(const Duration(seconds: 20));
    return _parse(res);
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .post(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
        .timeout(const Duration(seconds: 20));
    return _parse(res);
  }

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .put(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
        .timeout(const Duration(seconds: 20));
    return _parse(res);
  }

  Future<dynamic> patch(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .patch(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
        .timeout(const Duration(seconds: 20));
    return _parse(res);
  }

  Future<dynamic> delete(String path) async {
    final res = await http.delete(_uri(path), headers: _headers()).timeout(const Duration(seconds: 20));
    return _parse(res);
  }

  /// Sends one file as a multipart form.
  Future<dynamic> upload(
    String path, {
    required String field,
    required String filename,
    required List<int> bytes,
    Map<String, String> fields = const {},
  }) async {
    final req = http.MultipartRequest('POST', _uri(path))
      ..headers.addAll(_headers()..remove('Content-Type'))
      ..fields.addAll(fields)
      ..files.add(http.MultipartFile.fromBytes(field, bytes, filename: filename));
    final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 60)));
    if (res.statusCode == 413) throw const AdminApiException('Image is too large', 413);
    return _parse(res);
  }

  /// Full address of a file the API returned as a path.
  static String fileUrl(String path) => path.startsWith('/') ? '$baseUrl$path' : path;

  dynamic _parse(http.Response res) {
    Map<String, dynamic> decoded;
    try {
      final raw = jsonDecode(res.body);
      if (raw is! Map<String, dynamic>) {
        throw AdminApiException('Invalid response', res.statusCode);
      }
      decoded = raw;
    } catch (_) {
      throw AdminApiException('Server error (${res.statusCode})', res.statusCode);
    }

    if (res.statusCode == 401 && token != null) {
      logout();
    }
    if (decoded['success'] != true || res.statusCode < 200 || res.statusCode >= 300) {
      throw AdminApiException(
        (decoded['message'] as String?) ?? 'Request failed',
        res.statusCode,
      );
    }
    return decoded['data'];
  }
}
