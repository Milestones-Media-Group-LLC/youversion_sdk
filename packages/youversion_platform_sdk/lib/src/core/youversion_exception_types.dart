part of 'youversion_exception.dart';

/// Authentication or permission failure (`HTTP 401` / `HTTP 403`).
@immutable
final class YouVersionAuthException extends YouVersionApiException {
  /// Creates an authentication/authorization failure.
  const YouVersionAuthException({
    int statusCode = 401,
    required super.code,
    required super.message,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(
         statusCode: statusCode,
         kind: statusCode == 403
             ? YouVersionErrorKind.forbidden
             : YouVersionErrorKind.unauthorized,
       );

  /// Whether the API returned HTTP `401 Unauthorized`.
  bool get isUnauthorized => statusCode == 401;

  /// Whether the API returned HTTP `403 Forbidden`.
  bool get isForbidden => statusCode == 403;
}

/// Requested resource could not be found (`HTTP 404`).
@immutable
final class YouVersionNotFoundException extends YouVersionApiException {
  /// Creates a not-found exception.
  const YouVersionNotFoundException({
    super.statusCode = 404,
    required super.code,
    required super.message,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(kind: YouVersionErrorKind.notFound);
}

/// Upstream rate limit exceeded (`HTTP 429`).
@immutable
final class YouVersionRateLimitException extends YouVersionApiException {
  /// Creates a rate-limit exception with an optional [retryAfter] duration.
  const YouVersionRateLimitException({
    super.statusCode = 429,
    required super.code,
    required super.message,
    this.retryAfter,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(kind: YouVersionErrorKind.rateLimited);

  /// Suggested backoff delay parsed from the `Retry-After` header, if present.
  final Duration? retryAfter;
}

/// Request validation failure (`HTTP 400` / `HTTP 422`).
@immutable
final class YouVersionValidationException extends YouVersionApiException {
  /// Creates a validation exception.
  const YouVersionValidationException({
    int statusCode = 400,
    required super.code,
    required super.message,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(
         statusCode: statusCode,
         kind: statusCode == 422
             ? YouVersionErrorKind.unprocessableEntity
             : YouVersionErrorKind.badRequest,
       );
}

/// Other `4xx` HTTP client errors (`424` failed dependency, `418`, etc.).
@immutable
final class YouVersionClientException extends YouVersionApiException {
  /// Creates an HTTP client-side error exception.
  const YouVersionClientException({
    int statusCode = 400,
    required super.code,
    required super.message,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(
         statusCode: statusCode,
         kind: statusCode == 424
             ? YouVersionErrorKind.failedDependency
             : YouVersionErrorKind.clientError,
       );
}

/// Upstream `5xx` server failure.
@immutable
final class YouVersionServerException extends YouVersionApiException {
  /// Creates a server error exception.
  const YouVersionServerException({
    super.statusCode = 500,
    required super.code,
    required super.message,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(kind: YouVersionErrorKind.serverError);
}

/// Low-level transport or socket connectivity error.
@immutable
final class YouVersionNetworkException extends YouVersionApiException {
  /// Creates a network exception.
  const YouVersionNetworkException({
    super.statusCode,
    required super.code,
    required super.message,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(kind: YouVersionErrorKind.network);
}

/// HTTP request timeout exceeded.
@immutable
final class YouVersionTimeoutException extends YouVersionApiException {
  /// Creates a timeout exception with optional configured [timeout].
  const YouVersionTimeoutException({
    super.statusCode,
    required super.code,
    required super.message,
    this.timeout,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(kind: YouVersionErrorKind.timeout);

  /// Request timeout duration that elapsed, when known.
  final Duration? timeout;
}

/// Response parsing or contract decoding failure (e.g. invalid JSON).
@immutable
final class YouVersionDecodingException extends YouVersionApiException {
  /// Creates a decoding exception.
  const YouVersionDecodingException({
    super.statusCode,
    required super.code,
    required super.message,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(kind: YouVersionErrorKind.decoding);
}

/// Unclassified failure captured by the SDK or nano-service boundary.
@immutable
final class YouVersionUnknownException extends YouVersionApiException {
  /// Creates an unknown failure exception.
  const YouVersionUnknownException({
    super.statusCode,
    required super.code,
    required super.message,
    super.uri,
    super.method,
    super.responseBody,
    super.cause,
  }) : super(kind: YouVersionErrorKind.unknown);
}
