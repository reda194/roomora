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
    this.details,
  });

  /// Backend error code (e.g. `PRODUCT_NOT_FOUND`), or `NETWORK_ERROR` /
  /// `TIMEOUT` / `BAD_RESPONSE` for client-side failures.
  final String code;
  final String message;
  final int? statusCode;
  final String? requestId;

  /// Machine-readable context from `error.details`, e.g. which product is
  /// out of stock. Never shown to users as-is.
  final Object? details;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  /// Short text safe to show to users (never raw server internals).
  String get userMessage => switch (code) {
    'NETWORK_ERROR' => 'No connection. Check your internet and try again.',
    'TIMEOUT' => 'The server took too long to respond. Try again.',
    // CATALOG_… is the code older backend versions used.
    'DATA_SOURCE_UNAVAILABLE' || 'CATALOG_DATA_SOURCE_UNAVAILABLE' =>
      'The store is temporarily unavailable. Try again soon.',
    'RATE_LIMITED' => 'Too many requests. Wait a moment and try again.',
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
  }) {
    final params = <String, String>{
      for (final e in query.entries)
        if (e.value != null && '${e.value}'.isNotEmpty) e.key: '${e.value}',
    };
    final uri = _base
        .resolve(path)
        .replace(queryParameters: params.isEmpty ? null : params);
    return _send('GET', uri, authenticated: authenticated);
  }

  /// POST [body] as JSON to [path]; [headers] are added to the request
  /// (e.g. `Idempotency-Key`).
  Future<Map<String, dynamic>> post(
    String path, {
    required Map<String, Object?> body,
    Map<String, String> headers = const {},
    bool authenticated = false,
  }) => _send(
    'POST',
    _base.resolve(path),
    body: body,
    extraHeaders: headers,
    authenticated: authenticated,
  );

  /// DELETE [path]. A `204 No Content` reply resolves to an empty map.
  Future<Map<String, dynamic>> delete(
    String path, {
    bool authenticated = false,
  }) => _send('DELETE', _base.resolve(path), authenticated: authenticated);

  Future<Map<String, dynamic>> _send(
    String method,
    Uri uri, {
    Map<String, Object?>? body,
    Map<String, String> extraHeaders = const {},
    required bool authenticated,
  }) async {
    final headers = {'Accept': 'application/json', ...extraHeaders};
    if (body != null) headers['Content-Type'] = 'application/json';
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

    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _http.send(request).timeout(timeout),
      ).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(code: 'TIMEOUT', message: 'Request timed out');
    } on SocketException {
      throw const ApiException(code: 'NETWORK_ERROR', message: 'No network');
    } on http.ClientException {
      throw const ApiException(code: 'NETWORK_ERROR', message: 'No network');
    }

    final Object? decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        code: 'BAD_RESPONSE',
        message: 'Unexpected response from the server',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded == null) return const {};
      throw ApiException(
        code: 'BAD_RESPONSE',
        message: 'Unexpected response from the server',
        statusCode: response.statusCode,
      );
    }

    final error = decoded is Map<String, dynamic> ? decoded['error'] : null;
    throw ApiException(
      code: error is Map && error['code'] is String
          ? error['code'] as String
          : 'HTTP_${response.statusCode}',
      message: error is Map && error['message'] is String
          ? error['message'] as String
          : 'Request failed',
      statusCode: response.statusCode,
      requestId: decoded is Map<String, dynamic>
          ? decoded['requestId'] as String?
          : null,
      details: error is Map ? error['details'] : null,
    );
  }

  void close() => _http.close();
}
