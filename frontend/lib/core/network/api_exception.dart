/// Errors raised by the data layer, with messages the UI can show as-is
/// (SPEC R-14, R-24).
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// HTTP 404: the resource no longer exists.
class NotFoundException extends ApiException {
  const NotFoundException([
    super.message = 'This employee no longer exists. Refresh the list.',
  ]);
}

/// The response was not the JSON shape the app expects.
class MalformedResponseException extends ApiException {
  const MalformedResponseException([
    super.message = 'The server sent an unexpected response.',
  ]);
}

/// HTTP 422: Laravel validation errors, keyed by field name (SPEC R-21).
class ValidationException extends ApiException {
  const ValidationException(super.message, this.fieldErrors);

  /// First message per field, e.g. `{'email': 'The email has already been taken.'}`.
  final Map<String, String> fieldErrors;
}
