import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_endpoints.dart';

typedef UnauthorizedCallback = void Function();

class ApiClient {
  final http.Client _client;
  final FlutterSecureStorage _storage;
  static const _timeout = Duration(seconds: 30);

  static UnauthorizedCallback? onUnauthorized;

  ApiClient({http.Client? client, FlutterSecureStorage? storage})
      : _client = client ?? http.Client(),
        _storage = storage ?? const FlutterSecureStorage();

  Future<Map<String, String>> _headers({bool auth = false}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (auth) {
      final token = await _storage.read(key: 'access_token');
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) async {
    final uri = Uri.parse('${ApiEndpoints.baseUrl}$path');
    final response = await _client
        .post(uri, headers: await _headers(auth: auth),
            body: body != null ? jsonEncode(body) : null)
        .timeout(_timeout);
    return _handleResponse(response, auth: auth);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    bool auth = false,
  }) async {
    final uri = Uri.parse('${ApiEndpoints.baseUrl}$path');
    final response = await _client
        .get(uri, headers: await _headers(auth: auth))
        .timeout(_timeout);
    return _handleResponse(response, auth: auth);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) async {
    final uri = Uri.parse('${ApiEndpoints.baseUrl}$path');
    final response = await _client
        .patch(uri, headers: await _headers(auth: auth),
            body: body != null ? jsonEncode(body) : null)
        .timeout(_timeout);
    return _handleResponse(response, auth: auth);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    bool auth = false,
  }) async {
    final uri = Uri.parse('${ApiEndpoints.baseUrl}$path');
    final response = await _client
        .delete(uri, headers: await _headers(auth: auth))
        .timeout(_timeout);
    return _handleResponse(response, auth: auth);
  }

  Future<List<dynamic>> getList(
    String path, {
    bool auth = false,
  }) async {
    final uri = Uri.parse('${ApiEndpoints.baseUrl}$path');
    final response = await _client
        .get(uri, headers: await _headers(auth: auth))
        .timeout(_timeout);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty || response.body == 'null') return [];
      return jsonDecode(response.body) as List<dynamic>;
    }
    _checkUnauthorized(response.statusCode, auth: auth);
    throw ApiException(response.statusCode, _parseError(response.body));
  }

  Map<String, dynamic> _handleResponse(http.Response response, {bool auth = false}) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty || response.body == 'null') return {};
      return jsonDecode(response.body) as Map<String, dynamic>;
    }
    _checkUnauthorized(response.statusCode, auth: auth);
    throw ApiException(response.statusCode, _parseError(response.body));
  }

  void _checkUnauthorized(int statusCode, {bool auth = false}) {
    if (auth && statusCode == 401 && onUnauthorized != null) {
      onUnauthorized!();
    }
  }

  String _parseError(String body) {
    try {
      final json = jsonDecode(body);
      final msg = json['message'];
      if (msg is List) return msg.join(', ');
      return msg as String? ?? 'Unknown error';
    } catch (_) {
      return 'Unknown error';
    }
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}