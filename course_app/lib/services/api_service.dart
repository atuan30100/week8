import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// REST API boundary for Laravel backend.
class ApiService {
  ApiService({String? baseUrl}) : baseUrl = baseUrl ?? defaultBaseUrl;

  static String get defaultBaseUrl {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (configured.isNotEmpty) return configured;
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8000/api'
        : 'http://127.0.0.1:8000/api';
  }

  final String baseUrl;

  Uri authenticatedUri(String path) {
    final uri = Uri.parse('$baseUrl$path');
    if (uri.scheme != 'https' &&
        (uri.scheme != 'http' ||
            !const {'localhost', '127.0.0.1', '::1', '10.0.2.2'}
                .contains(uri.host))) {
      throw ArgumentError('Authenticated requests require HTTPS.');
    }
    return uri;
  }

  Future<Map<String, dynamic>> getObject(String path) async {
    final response = await http.get(Uri.parse('$baseUrl$path'));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = response.reasonPhrase ?? 'Request failed';
      try {
        final value = jsonDecode(response.body);
        if (value is Map<String, dynamic>) {
          detail = value['message']?.toString() ??
              value['error']?.toString() ??
              detail;
        } else if (response.body.isNotEmpty) {
          detail = response.body;
        }
      } catch (_) {}
      throw Exception('API ${response.statusCode}: $detail');
    }
    return decodeResponse(response.body);
  }

  Future<List<dynamic>> getList(String path) async {
    final response = await http.get(Uri.parse('$baseUrl$path'));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('API ${response.statusCode}: ${response.reasonPhrase}');
    }

    final value = jsonDecode(response.body);
    if (value is List<dynamic>) return value;
    if (value is Map<String, dynamic> && value['data'] is List<dynamic>) {
      return value['data'] as List<dynamic>;
    }
    throw const FormatException('Expected a JSON list');
  }

  Future<Map<String, dynamic>> postObject(
    String path,
    Map<String, dynamic> body, {
    String? bearerToken,
  }) async {
    final uri = bearerToken == null
        ? Uri.parse('$baseUrl$path')
        : authenticatedUri(path);
    final response = await http.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        if (bearerToken != null) 'Authorization': 'Bearer $bearerToken',
      },
      body: jsonEncode(body),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = response.reasonPhrase ?? 'Request failed';
      try {
        final value = jsonDecode(response.body);
        if (value is Map<String, dynamic>) {
          detail = value['message']?.toString() ??
              value['error']?.toString() ??
              detail;
        } else if (response.body.isNotEmpty) {
          detail = response.body;
        }
      } catch (_) {}
      throw Exception('API ${response.statusCode}: $detail');
    }
    return decodeResponse(response.body);
  }

  Future<Map<String, dynamic>> decodeResponse(String body) async {
    try {
      final value = jsonDecode(body);
      if (value is Map<String, dynamic>) return value;
      throw const FormatException('Expected a JSON object');
    } on FormatException {
      rethrow;
    } on PlatformException catch (error) {
      debugPrint('API response error: $error');
      rethrow;
    }
  }
}
