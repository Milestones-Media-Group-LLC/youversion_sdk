import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';

/// Semantic classification of failures surfaced by the YouVersion SDK.
enum YouVersionErrorKind {
  badRequest,
  unauthorized,
  forbidden,
  notFound,
  unprocessableEntity,
  failedDependency,
  rateLimited,
  clientError,
  serverError,
  network,
  timeout,
  decoding,
  unknown,
}

/// Structured exception thrown when a YouVersion API request or response fails.
@immutable
final class YouVersionApiException implements Exception {
  /// Creates a [YouVersionApiException].
  const YouVersionApiException({
    this.statusCode,
    required this.code,
    required this.message,
    this.kind = YouVersionErrorKind.unknown,
    this.uri,
    this.method,
    this.responseBody,
    this.cause,
  });

  /// Builds a [YouVersionApiException] from a non-2xx HTTP response.
  factory YouVersionApiException.fromResponse(
    http.Response response, {
    required String method,
    required Uri uri,
  }) {
    final status = response.statusCode;
    final body = response.body;
    final parsed = _extractErrorPayload(body);
    final kind = kindForStatusCode(status);
    final defaultMessage = response.reasonPhrase?.trim().isNotEmpty == true
        ? response.reasonPhrase!.trim()
        : 'HTTP $status error';

    return YouVersionApiException(
      statusCode: status,
      code: parsed.code ?? 'http_$status',
      message: parsed.message ?? defaultMessage,
      kind: kind,
      uri: sanitizeUri(uri),
      method: method,
      responseBody: body.isEmpty ? null : body,
    );
  }

  /// HTTP status code if the failure originated from an HTTP response.
  final int? statusCode;

  /// Machine-readable error code (from payload `code`/`error` or `http_<status>`).
  final String code;

  /// Human-readable error message.
  final String message;

  /// High-level semantic category for programmatic recovery.
  final YouVersionErrorKind kind;

  /// Request URI associated with the failure, when known.
  final Uri? uri;

  /// HTTP method (`GET`, `POST`, `PATCH`, `DELETE`), when known.
  final String? method;

  /// Raw response body when available.
  final String? responseBody;

  /// Underlying client or format exception, when applicable.
  final Object? cause;

  /// Whether the error indicates missing/invalid credentials or permissions.
  bool get isAuthError =>
      kind == YouVersionErrorKind.unauthorized ||
      kind == YouVersionErrorKind.forbidden;

  /// Whether the target resource was not found (HTTP 404).
  bool get isNotFound => kind == YouVersionErrorKind.notFound;

  /// Whether retrying the request may succeed (424, 429, 5xx, network, timeout).
  bool get isRetryable =>
      kind == YouVersionErrorKind.failedDependency ||
      kind == YouVersionErrorKind.rateLimited ||
      kind == YouVersionErrorKind.serverError ||
      kind == YouVersionErrorKind.network ||
      kind == YouVersionErrorKind.timeout;

  /// Maps an HTTP status code to a [YouVersionErrorKind].
  static YouVersionErrorKind kindForStatusCode(int statusCode) {
    return switch (statusCode) {
      400 => YouVersionErrorKind.badRequest,
      401 => YouVersionErrorKind.unauthorized,
      403 => YouVersionErrorKind.forbidden,
      404 => YouVersionErrorKind.notFound,
      422 => YouVersionErrorKind.unprocessableEntity,
      424 => YouVersionErrorKind.failedDependency,
      429 => YouVersionErrorKind.rateLimited,
      >= 400 && < 500 => YouVersionErrorKind.clientError,
      >= 500 && < 600 => YouVersionErrorKind.serverError,
      _ => YouVersionErrorKind.unknown,
    };
  }

  @override
  String toString() {
    final statusPart = statusCode != null ? 'status=$statusCode, ' : '';
    final endpointPart = method != null && uri != null
        ? ' [$method ${uri!.path}]'
        : '';
    return 'YouVersionApiException($statusPart'
        'code=$code, kind=${kind.name}: $message)$endpointPart';
  }

  static ({String? code, String? message}) _extractErrorPayload(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return (code: null, message: null);
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<Object?, Object?>) {
        return (code: null, message: trimmed);
      }
      final fault = decoded['fault'];
      if (fault is Map<Object?, Object?>) {
        final detail = fault['detail'];
        final faultCode = detail is Map<Object?, Object?>
            ? detail['errorcode']?.toString().trim()
            : null;
        final faultMsg = fault['faultstring']?.toString().trim();
        return (
          code: _nonEmpty(faultCode),
          message: _nonEmpty(faultMsg) ?? trimmed,
        );
      }
      final msg =
          decoded['message'] ??
          decoded['error_description'] ??
          decoded['detail'] ??
          decoded['error'];
      final code = decoded['code'] ?? decoded['error'];
      return (
        code: _nonEmpty(code?.toString().trim()),
        message: _nonEmpty(msg?.toString().trim()),
      );
    } on FormatException {
      return (code: null, message: trimmed);
    }
  }

  static const Set<String> _sensitiveQueryKeys = <String>{
    'app_key',
    'api_key',
    'apikey',
    'token',
    'access_token',
    'refresh_token',
    'authorization',
    'key',
    'secret',
  };

  static final RegExp _sensitiveQueryRegex = RegExp(
    r'([?&](?:app_key|api_key|apikey|token|access_token|refresh_token|'
    r'authorization|key|secret)=)[^&\s)'
    "'"
    r'"]+',
    caseSensitive: false,
  );

  /// Returns [uri] with sensitive query parameter values redacted.
  static Uri sanitizeUri(Uri uri) {
    if (!uri.hasQuery) return uri;
    final all = uri.queryParametersAll;
    var hasSensitive = false;
    for (final key in all.keys) {
      if (_sensitiveQueryKeys.contains(key.toLowerCase())) {
        hasSensitive = true;
        break;
      }
    }
    if (!hasSensitive) return uri;
    final sanitized = <String, Object>{
      for (final entry in all.entries)
        entry.key: _sensitiveQueryKeys.contains(entry.key.toLowerCase())
            ? '<redacted>'
            : (entry.value.length == 1 ? entry.value.first : entry.value),
    };
    return uri.replace(queryParameters: sanitized);
  }

  /// Redacts sensitive query parameter values embedded in [message].
  static String sanitizeMessage(String message) => message.replaceAllMapped(
    _sensitiveQueryRegex,
    (m) => '${m[1]}<redacted>',
  );

  /// Returns a copy of [error] with sensitive query parameter values redacted.
  static http.ClientException sanitizeClientException(
    http.ClientException error,
    Uri fallbackUri,
  ) => http.ClientException(
    sanitizeMessage(error.message),
    sanitizeUri(error.uri ?? fallbackUri),
  );

  static String? _nonEmpty(String? value) =>
      value == null || value.isEmpty ? null : value;
}
