/// Categories of errors that can happen when communicating with the API.
enum ApiErrorType {
  noInternet,
  timeout,
  notFound,
  server,
  invalidResponse,
  unknown,
}

/// Application-level exception containing a safe, user-friendly message.
///
/// Raw network/JSON exceptions are converted into [ApiException] at the data
/// layer so the UI never displays stack traces or technical error text.
class ApiException implements Exception {
  const ApiException({
    required this.type,
    required this.message,
    this.statusCode,
  });

  final ApiErrorType type;
  final String message;
  final int? statusCode;

  /// True when the error is likely caused by connectivity or request timeout.
  bool get isNetworkError =>
      type == ApiErrorType.noInternet || type == ApiErrorType.timeout;

  factory ApiException.noInternet() => const ApiException(
    type: ApiErrorType.noInternet,
    message:
        'Unable to connect. Please check your internet connection and try again.',
  );

  factory ApiException.timeout() => const ApiException(
    type: ApiErrorType.timeout,
    message: 'The request took too long to respond. Please try again.',
  );

  factory ApiException.notFound() => const ApiException(
    type: ApiErrorType.notFound,
    statusCode: 404,
    message: 'This customer record could not be found.',
  );

  factory ApiException.server({int? statusCode}) => ApiException(
    type: ApiErrorType.server,
    statusCode: statusCode,
    message:
        'Something went wrong while loading customer data. Please try again.',
  );

  factory ApiException.invalidResponse() => const ApiException(
    type: ApiErrorType.invalidResponse,
    message: 'We received an unexpected response from the server.',
  );

  factory ApiException.unknown() => const ApiException(
    type: ApiErrorType.unknown,
    message: 'An unexpected error occurred. Please try again.',
  );

  @override
  String toString() =>
      'ApiException(type: $type, statusCode: $statusCode, message: $message)';
}
