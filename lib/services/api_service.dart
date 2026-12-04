import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

/// Talks to the FixTrack REST API (see the backend API reference).
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  /// Leave empty to use the automatic address below.
  /// For a REAL phone on the same Wi-Fi as your PC, write your PC's address,
  /// for example: 'http://192.168.1.10:5000/api'
  static const String customBaseUrl = '';

  /// Prints every server response in the Run window (debug mode only).
  static const bool logResponses = true;

  /// The login token. Kept in memory for now (lost when the app closes).
  String? token;

  String get baseUrl {
    if (customBaseUrl.isNotEmpty) return customBaseUrl;
    if (kIsWeb) return 'http://localhost:5000/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000/api'; // Android emulator -> your PC
    }
    return 'http://localhost:5000/api';
  }

  Future<dynamic> get(String path,
          {Map<String, String>? query, bool auth = true}) =>
      _send('GET', path, query: query, auth: auth);

  Future<dynamic> post(String path, {Object? body, bool auth = true}) =>
      _send('POST', path, body: body, auth: auth);

  Future<dynamic> patch(String path, {Object? body, bool auth = true}) =>
      _send('PATCH', path, body: body, auth: auth);

  Future<dynamic> put(String path, {Object? body, bool auth = true}) =>
      _send('PUT', path, body: body, auth: auth);

  Future<http.Response> _request(
    String method,
    Uri uri,
    Map<String, String> headers,
    String? body,
  ) async {
    try {
      final Future<http.Response> request;
      switch (method) {
        case 'POST':
          request = http.post(uri, headers: headers, body: body);
          break;
        case 'PATCH':
          request = http.patch(uri, headers: headers, body: body);
          break;
        case 'PUT':
          request = http.put(uri, headers: headers, body: body);
          break;
        default:
          request = http.get(uri, headers: headers);
      }
      return await request.timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException(
          'Cannot reach the server. Check that the backend is running and the address is correct.');
    }
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool auth = true,
  }) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }

    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (auth && token != null) headers['Authorization'] = 'Bearer $token';

    final res = await _request(
        method, uri, headers, body == null ? null : jsonEncode(body));

    dynamic decoded;
    if (res.body.isNotEmpty) {
      try {
        decoded = jsonDecode(res.body);
      } catch (_) {
        decoded = null;
      }
    }

    if (kDebugMode && logResponses) {
      debugPrint('[API] $method $path -> ${res.statusCode} ${res.body}');
    }

    final ok = res.statusCode >= 200 && res.statusCode < 300;
    if (!ok) {
      String message = 'Request failed (${res.statusCode}).';
      if (decoded is Map && decoded['message'] != null) {
        message = decoded['message'].toString();
      } else if (res.statusCode == 401) {
        message = 'Please log in again.';
      }
      throw ApiException(message, res.statusCode);
    }

    if (decoded is Map && decoded.containsKey('data')) return decoded['data'];
    return decoded;
  }
}
