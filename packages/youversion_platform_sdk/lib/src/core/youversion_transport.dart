import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'json_parsers.dart';
import 'youversion_config.dart';
import 'youversion_exception.dart';

part 'http_youversion_transport.dart';

/// Abstract HTTP transport boundary shared by all L1 domain nano-services.
abstract interface class YouVersionTransport {
  /// Effective client configuration.
  YouVersionClientConfig get config;

  /// Builds a fully resolved [Uri] combining [YouVersionClientConfig.baseUri],
  /// [path], and non-null [queryParameters].
  Uri buildUri(String path, {Map<String, Object?>? queryParameters});

  /// Sends a `GET` request expecting a JSON object body.
  Future<Map<String, Object?>> getJson(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    String? acceptLanguage,
    bool includeAuthHeaders = true,
    bool includeBearerToken = true,
  });

  /// Sends a `GET` request returning `null` on HTTP `204` or an empty body.
  Future<Map<String, Object?>?> getJsonOrEmpty(
    String path, {
    Map<String, Object?>? queryParameters,
    Map<String, String>? headers,
    String? bearerToken,
    String? acceptLanguage,
    bool includeAuthHeaders = true,
    bool includeBearerToken = true,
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
  /// raw [http.Response] for endpoints such as `/data-exchange` or `/auth/token`.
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
  });

  /// Closes the underlying [http.Client] if owned by this transport.
  void close();
}
