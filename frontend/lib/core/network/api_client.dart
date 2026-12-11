import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_exception.dart';

/// Minimal JSON-over-HTTP client: base URL, timeout, headers, and mapping of
/// failures to [ApiException]s. Knows nothing about employees.
///
/// Every failure becomes an [ApiException] subclass with a message the UI can
/// show as-is:
///
/// | Situation                    | Exception                      |
/// |------------------------------|--------------------------------|
/// | no connection / DNS / refused| [ApiException]                 |
/// | no answer within [timeout]   | [ApiException]                 |
/// | HTTP 404                     | [NotFoundException]            |
/// | HTTP 422 (validation)        | [ValidationException]          |
/// | other non-2xx                | [ApiException] ("HTTP <code>") |
/// | 2xx with a non-JSON body     | [MalformedResponseException]   |
class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    // 75 s: Render's free plan sleeps when idle and the first request after
    // that can take 30-60 s while the server wakes up.
    this.timeout = const Duration(seconds: 75),
  }) : _http = httpClient ?? http.Client();

  /// e.g. `http://127.0.0.1:8000/api` (no trailing slash).
  final String baseUrl;

  /// Upper bound for one request, from sending it to reading the whole body.
  final Duration timeout;

  /// Injected in tests (`MockClient`); a real client otherwise.
  final http.Client _http;

  /// `Accept: application/json` also makes Laravel return errors as JSON.
  static const Map<String, String> _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  /// GET [path] with optional query parameters; returns the decoded JSON object.
  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  /// POST [body] as JSON to [path]; returns the decoded JSON object.
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body: body);

  /// PUT [body] as JSON to [path]; returns the decoded JSON object.
  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _send('PUT', path, body: body);

  /// DELETE [path]; completes when the server answers 2xx (usually 204).
  Future<void> delete(String path) => _send('DELETE', path);

  /// Full URL for [path], with [query] appended when it isn't empty.
  Uri uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$baseUrl$path');
    return (query == null || query.isEmpty)
        ? uri
        : uri.replace(queryParameters: query);
  }

  /// Sends one request and turns the outcome into JSON or an [ApiException].
  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
  }) async {
    final request = http.Request(method, uri(path, query))
      ..headers.addAll(_headers);
    if (body != null) request.body = jsonEncode(body);

    // Send *and* read the body inside one future, so the timeout covers both.
    Future<http.Response> roundTrip() async =>
        http.Response.fromStream(await _http.send(request));

    final http.Response response;
    try {
      response = await roundTrip().timeout(timeout);
    } on TimeoutException {
      throw ApiException(
        'The server at $baseUrl took too long to respond. '
        'If it was asleep it may be waking up: tap Retry in a moment.',
      );
    } on Exception {
      // SocketException, ClientException, ...: the server could not be reached at all.
      throw ApiException(
        'Could not reach the server at $baseUrl. Is the backend running?',
      );
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) {
      // 204 No Content (DELETE) has no body to decode.
      if (status == 204 || response.body.isEmpty) return const {};
      return _decode(response.body);
    }
    if (status == 422) throw _validationError(response.body);
    if (status == 404) throw const NotFoundException();
    throw ApiException('The server responded with an error (HTTP $status).');
  }

  /// Decodes a JSON object, or throws [MalformedResponseException] (e.g. an HTML error page).
  static Map<String, dynamic> _decode(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } on Object {
      throw const MalformedResponseException();
    }
  }

  /// Converts Laravel's 422 body into a [ValidationException]:
  ///
  /// `{"message": "...", "errors": {"email": ["Taken.", "..."]}}`
  ///   becomes `fieldErrors: {"email": "Taken."}` (first message per field,
  ///   which is what the form shows under each input).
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
