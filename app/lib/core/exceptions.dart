/// Error raised when the server answered with a non-2xx status.
class ApiException implements Exception {
  ApiException(this.statusCode, this.message, {this.errors = const {}, this.body});

  final int statusCode;
  final String message;

  /// Field-level validation errors returned by the API (field -> message).
  final Map<String, String> errors;

  /// Raw decoded body, used e.g. to read the server copy on a 409 conflict.
  final Map<String, dynamic>? body;

  bool get isUnauthorized => statusCode == 401;
  bool get isConflict => statusCode == 409;
  bool get isValidation => statusCode == 400;

  @override
  String toString() => message;
}

/// Error raised when the server could not be reached at all
/// (no internet, timeout, DNS failure, server down).
class NetworkException implements Exception {
  NetworkException([this.message = 'No connection to the server. Your changes are saved on this device.']);
  final String message;

  @override
  String toString() => message;
}

/// Error raised when the server returned something that is not valid JSON.
class InvalidResponseException implements Exception {
  InvalidResponseException([this.message = 'The server sent an invalid response.']);
  final String message;

  @override
  String toString() => message;
}

/// Turns any error into a short, user-friendly message.
String friendlyError(Object e) {
  if (e is ApiException || e is NetworkException || e is InvalidResponseException) return e.toString();
  return 'Something went wrong. Please try again.';
}
