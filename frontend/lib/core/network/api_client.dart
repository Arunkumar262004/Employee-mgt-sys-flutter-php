import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Minimal JSON-over-HTTP client: base URL, timeout, headers, and mapping of
/// failures to [ApiException]s. Knows nothing about employees.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 10),
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _http;

  static const Map<String, String> _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _send('PUT', path, body: body);

  Future<void> delete(String path) => _send('DELETE', path);

  Uri uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    return (query == null || query.isEmpty)
        ? uri
        : uri.replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final request = http.Request(method, uri(path, query))
      ..headers.addAll(_headers);
    if (body != null) request.body = jsonEncode(body);

    Future<http.Response> roundTrip() async =>
        http.Response.fromStream(await _http.send(request));

    final http.Response response;
    try {
      response = await roundTrip().timeout(timeout);
    } on TimeoutException {
      throw ApiException('The server at $baseUrl took too long to respond.');
    } on Exception {
      throw ApiException(
        'Could not reach the server at $baseUrl. Is the backend running?',
      );
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      if (status == 204 || response.body.isEmpty) return const {};
      return _decode(response.body);
    }
    if (status == 422) throw _validationError(response.body);
    if (status == 404) throw const NotFoundException();
    throw ApiException('The server responded with an error (HTTP $status).');
  }

  static Map<String, dynamic> _decode(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } on Object {
      throw const MalformedResponseException();
    }
  }

  static ValidationException _validationError(String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final errors = (json['errors'] as Map<String, dynamic>? ?? const {}).map(
        (field, messages) =>
            MapEntry(field, (messages as List<dynamic>).first.toString()),
      );
      return ValidationException(
        json['message'] as String? ?? 'Please fix the highlighted fields.',
        errors,
      );
    } on Object {
      return const ValidationException(
        'Please fix the highlighted fields.',
        {},
      );
    }
  }
}
