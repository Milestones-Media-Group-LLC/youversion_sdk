import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'json_parsers.dart';
import 'youversion_config.dart';
import 'youversion_exception.dart';

/// Abstract HTTP transport boundary shared by all L1 domain nano-services.
abstract interface class YouVersionTransport {
  /// Effective client configuration.
  YouVersionClientConfig get config;

  /// Builds a fully resolved [Uri] combining [config.baseUri], [path], and
  /// non-null [queryParameters].
  Uri buildUri(String path, {Map<String, Object?>? queryParameters});

  /// Sends a `GET` request expecting a JSON object body.
  Future<Map<String, Object?>> getJson(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    String? acceptLanguage,
    bool includeAuthHeaders = true,
  });

  /// Sends a `GET` request returning `null` on HTTP `204` or an empty body.
  Future<Map<String, Object?>?> getJsonOrEmpty(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    String? acceptLanguage,
    bool includeAuthHeaders = true,
  });

  /// Sends a `GET` request expecting a plain-text or CSS response body.
  Future<String> getText(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String accept = 'text/css',
    bool includeAuthHeaders = false,
  });

  /// Sends a `POST` request with a JSON body expecting a JSON object response.
  Future<Map<String, Object?>> postJson(
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    bool includeAppKeyHeader = true,
  });

  /// Sends a `PATCH` request with a JSON body expecting a JSON object response.
  Future<Map<String, Object?>> patchJson(
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
  });

  /// Sends a `DELETE` request expecting a 2xx (typically `204`) response.
  Future<void> deleteNoContent(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
  });

  /// Sends an HTTP request with optional redirect suppression, returning the
  /// raw [http.Response] for endpoints such as `/data-exchange`.
  Future<http.Response> sendRaw({
    required String method,
    required String path,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    Object? body,
    String? bearerToken,
    bool followRedirects = false,
    bool includeAppKeyHeader = false,
  });

  /// Closes the underlying [http.Client] if owned by this transport.
  void close();
}

/// Default `package:http` transport implementation supporting injectable
/// `http.Client` (including `MockClient`), request timeouts, auth headers, and
/// structured [YouVersionApiException] conversion.
final class HttpYouVersionTransport implements YouVersionTransport {
  /// Creates an HTTP transport bound to [config].
  ///
  /// When [httpClient] is provided, ownership stays with the caller so [close]
  /// does not close the injected client.
  HttpYouVersionTransport({required this.config, http.Client? httpClient})
    : _http = httpClient ?? http.Client(),
      _ownsClient = httpClient == null;

  @override
  final YouVersionClientConfig config;

  final http.Client _http;
  final bool _ownsClient;

  /// URL-encodes a single path parameter segment cleanly.
  static String encodePathSegment(String value) => Uri.encodeComponent(value);

  @override
  Uri buildUri(String path, {Map<String, Object?>? queryParameters}) {
    final basePath = config.baseUri.path.replaceAll(RegExp(r'/+$'), '');
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final fullPath = '$basePath$normalizedPath';

    final mergedQuery = <String, Object>{
      for (final entry in config.baseUri.queryParametersAll.entries)
        entry.key: entry.value.length == 1 ? entry.value.first : entry.value,
    };

    if (queryParameters != null) {
      for (final entry in queryParameters.entries) {
        final rawValue = entry.value;
        if (rawValue == null) continue;
        if (rawValue is Iterable<Object?>) {
          final items = <String>[
            for (final element in rawValue)
              if (element != null) element.toString(),
          ];
          if (items.isEmpty) continue;
          mergedQuery[entry.key] = items;
        } else {
          mergedQuery[entry.key] = rawValue.toString();
        }
      }
    }

    return config.baseUri.replace(
      path: fullPath,
      queryParameters: mergedQuery.isEmpty ? null : mergedQuery,
    );
  }

  @override
  Future<Map<String, Object?>> getJson(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    String? acceptLanguage,
    bool includeAuthHeaders = true,
  }) async {
    final decoded = await getJsonOrEmpty(
      path,
      queryParameters: queryParameters,
      headers: headers,
      bearerToken: bearerToken,
      acceptLanguage: acceptLanguage,
      includeAuthHeaders: includeAuthHeaders,
    );
    if (decoded == null) {
      throw YouVersionApiException(
        statusCode: 204,
        code: 'empty_response',
        message: 'Expected JSON body from GET $path, but response was empty.',
        kind: YouVersionErrorKind.decoding,
        method: 'GET',
        uri: buildUri(path, queryParameters: queryParameters),
      );
    }
    return decoded;
  }

  @override
  Future<Map<String, Object?>?> getJsonOrEmpty(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    String? acceptLanguage,
    bool includeAuthHeaders = true,
  }) async {
    final uri = buildUri(path, queryParameters: queryParameters);
    final reqHeaders = await _buildHeaders(
      extra: headers,
      bearerToken: bearerToken,
      acceptLanguage: acceptLanguage,
      includeAuthHeaders: includeAuthHeaders,
      includeContentType: false,
      accept: 'application/json',
    );
    final response = await _execute(
      method: 'GET',
      uri: uri,
      headers: reqHeaders,
      followRedirects: true,
    );
    _throwIfNot2xx(response, method: 'GET', uri: uri);
    if (response.statusCode == 204 || response.body.trim().isEmpty) {
      return null;
    }
    return _decodeJsonMap(response, method: 'GET', uri: uri);
  }

  @override
  Future<String> getText(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String accept = 'text/css',
    bool includeAuthHeaders = false,
  }) async {
    final uri = buildUri(path, queryParameters: queryParameters);
    final reqHeaders = await _buildHeaders(
      extra: headers,
      includeAuthHeaders: includeAuthHeaders,
      includeContentType: false,
      accept: accept,
    );
    final response = await _execute(
      method: 'GET',
      uri: uri,
      headers: reqHeaders,
      followRedirects: true,
    );
    _throwIfNot2xx(response, method: 'GET', uri: uri);
    return response.body;
  }

  @override
  Future<Map<String, Object?>> postJson(
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    bool includeAppKeyHeader = true,
  }) async {
    final uri = buildUri(path, queryParameters: queryParameters);
    final reqHeaders = await _buildHeaders(
      extra: headers,
      bearerToken: bearerToken,
      includeAuthHeaders: includeAppKeyHeader,
      includeContentType: body != null,
      accept: 'application/json',
    );
    final response = await _execute(
      method: 'POST',
      uri: uri,
      headers: reqHeaders,
      encodedBody: body == null ? null : jsonEncode(body),
      followRedirects: true,
    );
    _throwIfNot2xx(response, method: 'POST', uri: uri);
    if (response.body.trim().isEmpty) {
      return const <String, Object?>{};
    }
    return _decodeJsonMap(response, method: 'POST', uri: uri);
  }

  @override
  Future<Map<String, Object?>> patchJson(
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
  }) async {
    final uri = buildUri(path, queryParameters: queryParameters);
    final reqHeaders = await _buildHeaders(
      extra: headers,
      bearerToken: bearerToken,
      includeAuthHeaders: true,
      includeContentType: body != null,
      accept: 'application/json',
    );
    final response = await _execute(
      method: 'PATCH',
      uri: uri,
      headers: reqHeaders,
      encodedBody: body == null ? null : jsonEncode(body),
      followRedirects: true,
    );
    _throwIfNot2xx(response, method: 'PATCH', uri: uri);
    if (response.body.trim().isEmpty) {
      return const <String, Object?>{};
    }
    return _decodeJsonMap(response, method: 'PATCH', uri: uri);
  }

  @override
  Future<void> deleteNoContent(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
  }) async {
    final uri = buildUri(path, queryParameters: queryParameters);
    final reqHeaders = await _buildHeaders(
      extra: headers,
      bearerToken: bearerToken,
      includeAuthHeaders: true,
      includeContentType: false,
      accept: 'application/json',
    );
    final response = await _execute(
      method: 'DELETE',
      uri: uri,
      headers: reqHeaders,
      followRedirects: true,
    );
    _throwIfNot2xx(response, method: 'DELETE', uri: uri);
  }

  @override
  Future<http.Response> sendRaw({
    required String method,
    required String path,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    Object? body,
    String? bearerToken,
    bool followRedirects = false,
    bool includeAppKeyHeader = false,
  }) async {
    final uri = buildUri(path, queryParameters: queryParameters);
    final reqHeaders = await _buildHeaders(
      extra: headers,
      bearerToken: bearerToken,
      includeAuthHeaders: includeAppKeyHeader,
      includeContentType: body != null && body is! String,
      accept: null,
    );
    final encodedBody = body == null
        ? null
        : body is String
        ? body
        : jsonEncode(body);
    return _execute(
      method: method,
      uri: uri,
      headers: reqHeaders,
      encodedBody: encodedBody,
      followRedirects: followRedirects,
    );
  }

  @override
  void close() {
    if (_ownsClient) {
      _http.close();
    }
  }

  Future<Map<String, String>> _buildHeaders({
    Map<String, String>? extra,
    String? bearerToken,
    String? acceptLanguage,
    required bool includeAuthHeaders,
    required bool includeContentType,
    required String? accept,
  }) async {
    final result = <String, String>{...config.defaultHeaders};

    if (accept != null && !_hasHeaderIgnoreCase(result, 'accept')) {
      result['accept'] = accept;
    }
    if (includeContentType && !_hasHeaderIgnoreCase(result, 'content-type')) {
      result['content-type'] = 'application/json; charset=utf-8';
    }

    if (includeAuthHeaders) {
      final appKey = config.appKey?.trim();
      if (appKey != null && appKey.isNotEmpty) {
        result['x-yvp-app-key'] = appKey;
      }
      final appId = config.appId?.trim();
      if (appId != null && appId.isNotEmpty) {
        result['x-yvp-app-id'] = appId;
      }
    }

    final resolvedBearer = await config.resolveBearerToken(
      override: bearerToken,
    );
    if (resolvedBearer != null) {
      result['authorization'] =
          resolvedBearer.toLowerCase().startsWith('bearer ')
          ? resolvedBearer
          : 'Bearer $resolvedBearer';
    }

    final effectiveLanguage = acceptLanguage ?? config.defaultAcceptLanguage;
    if (effectiveLanguage != null && effectiveLanguage.trim().isNotEmpty) {
      result['accept-language'] = effectiveLanguage.trim();
    }

    if (extra != null) {
      result.addAll(extra);
    }
    return result;
  }

  Future<http.Response> _execute({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? encodedBody,
    required bool followRedirects,
  }) async {
    final request = http.Request(method, uri)
      ..followRedirects = followRedirects;
    request.headers.addAll(headers);
    if (encodedBody != null) {
      request.body = encodedBody;
    }

    try {
      final streamed = await _http.send(request).timeout(config.requestTimeout);
      return await http.Response.fromStream(
        streamed,
      ).timeout(config.requestTimeout);
    } on TimeoutException catch (err) {
      throw YouVersionApiException(
        code: 'timeout',
        message:
            'Request $method ${uri.path} timed out after '
            '${config.requestTimeout.inMilliseconds}ms.',
        kind: YouVersionErrorKind.timeout,
        uri: uri,
        method: method,
        cause: err,
      );
    } on http.ClientException catch (err) {
      throw YouVersionApiException(
        code: 'network_error',
        message: err.message,
        kind: YouVersionErrorKind.network,
        uri: uri,
        method: method,
        cause: err,
      );
    }
  }

  void _throwIfNot2xx(
    http.Response response, {
    required String method,
    required Uri uri,
  }) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw YouVersionApiException.fromResponse(
        response,
        method: method,
        uri: uri,
      );
    }
  }

  Map<String, Object?> _decodeJsonMap(
    http.Response response, {
    required String method,
    required Uri uri,
  }) {
    try {
      final decoded = jsonDecode(response.body);
      return asJsonMap(decoded, context: '$method ${uri.path}');
    } on FormatException catch (err) {
      throw YouVersionApiException(
        statusCode: response.statusCode,
        code: 'invalid_json',
        message: 'Failed to decode JSON response: ${err.message}',
        kind: YouVersionErrorKind.decoding,
        uri: uri,
        method: method,
        responseBody: response.body,
        cause: err,
      );
    }
  }

  static bool _hasHeaderIgnoreCase(Map<String, String> headers, String target) {
    final lower = target.toLowerCase();
    for (final key in headers.keys) {
      if (key.toLowerCase() == lower) return true;
    }
    return false;
  }
}
