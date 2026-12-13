part of 'youversion_transport.dart';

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
      for (final e in config.baseUri.queryParametersAll.entries)
        e.key: e.value.length == 1 ? e.value.first : e.value,
    };
    if (queryParameters != null) {
      for (final e in queryParameters.entries) {
        final v = e.value;
        if (v == null) continue;
        if (v is Iterable<Object?>) {
          final items = [for (final item in v) ?item?.toString()];
          if (items.isNotEmpty) mergedQuery[e.key] = items;
        } else {
          mergedQuery[e.key] = v.toString();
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
    bool includeBearerToken = true,
  }) async {
    final decoded = await getJsonOrEmpty(
      path,
      queryParameters: queryParameters,
      headers: headers,
      bearerToken: bearerToken,
      acceptLanguage: acceptLanguage,
      includeAuthHeaders: includeAuthHeaders,
      includeBearerToken: includeBearerToken,
    );
    if (decoded != null) return decoded;
    throw YouVersionDecodingException(
      statusCode: 204,
      code: 'empty_response',
      message: 'Expected JSON body from GET $path, but response was empty.',
      method: 'GET',
      uri: YouVersionApiException.sanitizeUri(
        buildUri(path, queryParameters: queryParameters),
      ),
    );
  }

  @override
  Future<Map<String, Object?>?> getJsonOrEmpty(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    String? acceptLanguage,
    bool includeAuthHeaders = true,
    bool includeBearerToken = true,
  }) async {
    final (:uri, :response) = await _send(
      'GET',
      path,
      queryParameters: queryParameters,
      headers: headers,
      bearerToken: bearerToken,
      acceptLanguage: acceptLanguage,
      includeAuthHeaders: includeAuthHeaders,
      includeBearerToken: includeBearerToken,
    );
    if (response.statusCode == 204 || response.body.trim().isEmpty) return null;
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
    final (:uri, :response) = await _send(
      'GET',
      path,
      queryParameters: queryParameters,
      headers: headers,
      accept: accept,
      includeAuthHeaders: includeAuthHeaders,
    );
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
  }) => _sendJsonMutation(
    'POST',
    path,
    body: body,
    queryParameters: queryParameters,
    headers: headers,
    bearerToken: bearerToken,
    includeAuthHeaders: includeAppKeyHeader,
  );

  @override
  Future<Map<String, Object?>> patchJson(
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
  }) => _sendJsonMutation(
    'PATCH',
    path,
    body: body,
    queryParameters: queryParameters,
    headers: headers,
    bearerToken: bearerToken,
    includeAuthHeaders: true,
  );

  Future<Map<String, Object?>> _sendJsonMutation(
    String method,
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    required bool includeAuthHeaders,
  }) async {
    final (:uri, :response) = await _send(
      method,
      path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      bearerToken: bearerToken,
      includeAuthHeaders: includeAuthHeaders,
    );
    if (response.body.trim().isEmpty) return const <String, Object?>{};
    return _decodeJsonMap(response, method: method, uri: uri);
  }

  @override
  Future<void> deleteNoContent(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
  }) async {
    await _send(
      'DELETE',
      path,
      queryParameters: queryParameters,
      headers: headers,
      bearerToken: bearerToken,
    );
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
    bool includeBearerToken = true,
    Uri? uriOverride,
  }) async {
    final (:uri, :response) = await _send(
      method,
      path,
      body: body,
      queryParameters: queryParameters,
      headers: headers,
      bearerToken: bearerToken,
      includeAuthHeaders: includeAppKeyHeader,
      includeBearerToken: includeBearerToken,
      uriOverride: uriOverride,
      accept: null,
      followRedirects: followRedirects,
      throwOnError: false,
    );
    return response;
  }

  @override
  void close() {
    if (_ownsClient) _http.close();
  }

  Future<({Uri uri, http.Response response})> _send(
    String method,
    String path, {
    Object? body,
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    String? acceptLanguage,
    bool includeAuthHeaders = true,
    bool includeBearerToken = true,
    Uri? uriOverride,
    String? accept = 'application/json',
    bool followRedirects = true,
    bool throwOnError = true,
  }) async {
    final uri = uriOverride ?? buildUri(path, queryParameters: queryParameters);
    final reqHeaders = await _buildHeaders(
      extra: headers,
      bearerToken: bearerToken,
      acceptLanguage: acceptLanguage,
      includeAuthHeaders: includeAuthHeaders,
      includeBearerToken: includeBearerToken,
      includeContentType: body != null && body is! String,
      accept: accept,
    );
    final encoded = body == null
        ? null
        : (body is String ? body : jsonEncode(body));
    final response = await _execute(
      method: method,
      uri: uri,
      headers: reqHeaders,
      encodedBody: encoded,
      followRedirects: followRedirects,
    );
    if (throwOnError) _throwIfNot2xx(response, method: method, uri: uri);
    return (uri: uri, response: response);
  }

  Future<Map<String, String>> _buildHeaders({
    Map<String, String>? extra,
    String? bearerToken,
    String? acceptLanguage,
    required bool includeAuthHeaders,
    required bool includeBearerToken,
    required bool includeContentType,
    required String? accept,
  }) async {
    final result = <String, String>{...config.defaultHeaders};
    if (accept != null && !_hasHeader(result, 'accept')) {
      result['accept'] = accept;
    }
    if (includeContentType && !_hasHeader(result, 'content-type')) {
      result['content-type'] = 'application/json; charset=utf-8';
    }
    if (includeAuthHeaders) {
      _setIfNotBlank(result, 'x-yvp-app-key', config.appKey);
      _setIfNotBlank(result, 'x-yvp-app-id', config.appId);
    }
    if (includeBearerToken) {
      final resolvedBearer = await config.resolveBearerToken(
        override: bearerToken,
      );
      if (resolvedBearer != null) {
        result['authorization'] =
            resolvedBearer.toLowerCase().startsWith('bearer ')
            ? resolvedBearer
            : 'Bearer $resolvedBearer';
      }
    }
    _setIfNotBlank(
      result,
      'accept-language',
      acceptLanguage ?? config.defaultAcceptLanguage,
    );
    if (extra != null) result.addAll(extra);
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
    if (encodedBody != null) request.body = encodedBody;
    try {
      final streamed = await _http.send(request).timeout(config.requestTimeout);
      return await http.Response.fromStream(
        streamed,
      ).timeout(config.requestTimeout);
    } on TimeoutException catch (err) {
      throw YouVersionTimeoutException(
        code: 'timeout',
        message:
            'Request $method ${uri.path} timed out after '
            '${config.requestTimeout.inMilliseconds}ms.',
        timeout: config.requestTimeout,
        uri: YouVersionApiException.sanitizeUri(uri),
        method: method,
        cause: err,
      );
    } on http.ClientException catch (err) {
      throw YouVersionNetworkException(
        code: 'network_error',
        message: YouVersionApiException.sanitizeMessage(err.message),
        uri: YouVersionApiException.sanitizeUri(uri),
        method: method,
        cause: YouVersionApiException.sanitizeClientException(err, uri),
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
      return asJsonMap(
        jsonDecode(response.body),
        context: '$method ${uri.path}',
      );
    } on FormatException catch (err) {
      throw YouVersionDecodingException(
        statusCode: response.statusCode,
        code: 'invalid_json',
        message: 'Failed to decode JSON response: ${err.message}',
        uri: YouVersionApiException.sanitizeUri(uri),
        method: method,
        responseBody: response.body,
        cause: err,
      );
    }
  }

  static void _setIfNotBlank(
    Map<String, String> headers,
    String key,
    String? value,
  ) {
    final trimmed = value?.trim();
    if (trimmed != null && trimmed.isNotEmpty) headers[key] = trimmed;
  }

  static bool _hasHeader(Map<String, String> headers, String target) =>
      headers.keys.any((k) => k.toLowerCase() == target);
}
