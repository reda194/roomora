import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// A failed call to the Roomora API, mapped from the backend's error
/// envelope `{ "error": { "code", "message" }, "requestId", ... }`.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
    this.requestId,
  });

  /// Backend error code (e.g. `PRODUCT_NOT_FOUND`), or `NETWORK_ERROR` /
  /// `TIMEOUT` / `BAD_RESPONSE` for client-side failures.
  final String code;
  final String message;
  final int? statusCode;
  final String? requestId;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  /// Short text safe to show to users (never raw server internals).
  String get userMessage => switch (code) {
    'NETWORK_ERROR' => 'No connection. Check your internet and try again.',
    'TIMEOUT' => 'The server took too long to respond. Try again.',
    'CATALOG_DATA_SOURCE_UNAVAILABLE' =>
      'The store is temporarily unavailable. Try again soon.',
    _ when isUnauthorized => 'Your session has expired. Sign in again.',
    _ when (statusCode ?? 0) >= 500 =>
      'Something went wrong on our side. Try again.',
    _ => message,
  };

  @override
  String toString() => 'ApiException($statusCode $code: $message)';
}

/// Supplies the current user's access token, or `null` when signed out.
typedef AccessTokenProvider = String? Function();

/// JSON client for the Roomora NestJS API.
class ApiClient {
  ApiClient({
    required String baseUrl,
    required AccessTokenProvider accessToken,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _base = Uri.parse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/'),
       _accessToken = accessToken,
       _http = httpClient ?? http.Client();

  final Uri _base;
  final AccessTokenProvider _accessToken;
  final http.Client _http;
  final Duration timeout;

  /// GET [path] (relative to the base URL, e.g. `products`) and decode JSON.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, Object?> query = const {},
    bool authenticated = false,
  }) async {
    final params = <String, String>{
      for (final e in query.entries)
        if (e.value != null && '${e.value}'.isNotEmpty) e.key: '${e.value}',
    };
    final uri = _base
        .resolve(path)
        .replace(queryParameters: params.isEmpty ? null : params);

    final headers = {'Accept': 'application/json'};
    final token = _accessToken();
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    } else if (authenticated) {
      throw const ApiException(
        code: 'UNAUTHENTICATED',
        message: 'Sign in to continue.',
        statusCode: 401,
      );
    }

    final http.Response response;
    try {
      response = await _http.get(uri, headers: headers).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(code: 'TIMEOUT', message: 'Request timed out');
    } on SocketException {
      throw const ApiException(code: 'NETWORK_ERROR', message: 'No network');
    } on http.ClientException {
      throw const ApiException(code: 'NETWORK_ERROR', message: 'No network');
    }

    final Object? body;
    try {
      body = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        code: 'BAD_RESPONSE',
        message: 'Unexpected response from the server',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body is Map<String, dynamic>) return body;
      throw ApiException(
        code: 'BAD_RESPONSE',
        message: 'Unexpected response from the server',
        statusCode: response.statusCode,
      );
    }

    final error = body is Map<String, dynamic> ? body['error'] : null;
    throw ApiException(
      code: error is Map && error['code'] is String
          ? error['code'] as String
          : 'HTTP_${response.statusCode}',
      message: error is Map && error['message'] is String
          ? error['message'] as String
          : 'Request failed',
      statusCode: response.statusCode,
      requestId: body is Map<String, dynamic>
          ? body['requestId'] as String?
          : null,
    );
  }

  void close() => _http.close();
}
