import 'dart:async';

import 'package:meta/meta.dart';

/// Asynchronous or synchronous provider returning an OAuth/JWT bearer token
/// for user-scoped YouVersion Platform endpoints.
typedef YouVersionBearerTokenProvider = FutureOr<String?> Function();

/// Target API Gateway environment for the YouVersion Platform REST API.
enum YouVersionEnvironment {
  /// Production API Gateway (`https://api.youversion.com`).
  production('https://api.youversion.com'),

  /// Sandbox / Dev API Gateway (`https://api-dev.youversion.com`).
  sandbox('https://api-dev.youversion.com');

  const YouVersionEnvironment(this.baseUrl);

  /// Canonical origin URL for this environment.
  final String baseUrl;

  /// Parsed [Uri] for this environment.
  Uri get baseUri => Uri.parse(baseUrl);
}

/// Immutable configuration for [YouVersionClient] and individual nano-services.
@immutable
final class YouVersionClientConfig {
  /// Creates a client configuration.
  ///
  /// Trailing slashes in [baseUri] are normalized so endpoint paths join
  /// cleanly even when routing through a custom reverse-proxy prefix.
  YouVersionClientConfig({
    Uri? baseUri,
    this.appKey,
    this.appId,
    this.bearerToken,
    this.bearerTokenProvider,
    this.defaultAcceptLanguage,
    this.requestTimeout = const Duration(seconds: 15),
    Map<String, String> defaultHeaders = const <String, String>{},
  }) : baseUri = _normalizeBaseUri(
         baseUri ?? YouVersionEnvironment.production.baseUri,
       ),
       defaultHeaders = Map<String, String>.unmodifiable(
         Map<String, String>.from(defaultHeaders),
       );

  /// Creates a configuration targeting [YouVersionEnvironment.production].
  factory YouVersionClientConfig.production({
    String? appKey,
    String? appId,
    String? bearerToken,
    YouVersionBearerTokenProvider? bearerTokenProvider,
    String? defaultAcceptLanguage,
    Duration requestTimeout = const Duration(seconds: 15),
    Map<String, String> defaultHeaders = const <String, String>{},
  }) => YouVersionClientConfig(
    baseUri: YouVersionEnvironment.production.baseUri,
    appKey: appKey,
    appId: appId,
    bearerToken: bearerToken,
    bearerTokenProvider: bearerTokenProvider,
    defaultAcceptLanguage: defaultAcceptLanguage,
    requestTimeout: requestTimeout,
    defaultHeaders: defaultHeaders,
  );

  /// Creates a configuration targeting [YouVersionEnvironment.sandbox].
  factory YouVersionClientConfig.sandbox({
    String? appKey,
    String? appId,
    String? bearerToken,
    YouVersionBearerTokenProvider? bearerTokenProvider,
    String? defaultAcceptLanguage,
    Duration requestTimeout = const Duration(seconds: 15),
    Map<String, String> defaultHeaders = const <String, String>{},
  }) => YouVersionClientConfig(
    baseUri: YouVersionEnvironment.sandbox.baseUri,
    appKey: appKey,
    appId: appId,
    bearerToken: bearerToken,
    bearerTokenProvider: bearerTokenProvider,
    defaultAcceptLanguage: defaultAcceptLanguage,
    requestTimeout: requestTimeout,
    defaultHeaders: defaultHeaders,
  );

  /// Normalized API Gateway base URI.
  final Uri baseUri;

  /// YouVersion Platform App Key sent in `x-yvp-app-key` (or `app_key` query
  /// parameter for font stylesheets).
  final String? appKey;

  /// Optional YouVersion Platform App ID sent in `x-yvp-app-id`.
  final String? appId;

  /// Static bearer access token sent as `Authorization: Bearer <token>`.
  final String? bearerToken;

  /// Dynamic bearer token callback evaluated when [bearerToken] is not
  /// overridden per call.
  final YouVersionBearerTokenProvider? bearerTokenProvider;

  /// Optional default `Accept-Language` header applied to localized requests.
  final String? defaultAcceptLanguage;

  /// Timeout applied to every outgoing HTTP request.
  final Duration requestTimeout;

  /// Additional default headers applied before request-specific overrides.
  final Map<String, String> defaultHeaders;

  /// Resolves the effective bearer token for a request, preferring [override],
  /// then [bearerTokenProvider], then [bearerToken].
  Future<String?> resolveBearerToken({String? override}) async {
    final trimmedOverride = _trimOrNull(override);
    if (trimmedOverride != null) {
      return trimmedOverride;
    }
    if (bearerTokenProvider != null) {
      final provided = _trimOrNull(await bearerTokenProvider!());
      if (provided != null) {
        return provided;
      }
    }
    return _trimOrNull(bearerToken);
  }

  /// Returns a copy with selectively overridden configuration fields.
  YouVersionClientConfig copyWith({
    Uri? baseUri,
    String? appKey,
    String? appId,
    String? bearerToken,
    YouVersionBearerTokenProvider? bearerTokenProvider,
    String? defaultAcceptLanguage,
    Duration? requestTimeout,
    Map<String, String>? defaultHeaders,
  }) => YouVersionClientConfig(
    baseUri: baseUri ?? this.baseUri,
    appKey: appKey ?? this.appKey,
    appId: appId ?? this.appId,
    bearerToken: bearerToken ?? this.bearerToken,
    bearerTokenProvider: bearerTokenProvider ?? this.bearerTokenProvider,
    defaultAcceptLanguage: defaultAcceptLanguage ?? this.defaultAcceptLanguage,
    requestTimeout: requestTimeout ?? this.requestTimeout,
    defaultHeaders: defaultHeaders ?? this.defaultHeaders,
  );

  @override
  String toString() =>
      'YouVersionClientConfig('
      'baseUri: $baseUri, '
      'hasAppKey: ${appKey?.trim().isNotEmpty == true}, '
      'hasAppId: ${appId?.trim().isNotEmpty == true}, '
      'hasBearerToken: ${bearerToken?.trim().isNotEmpty == true}, '
      'hasBearerTokenProvider: ${bearerTokenProvider != null})';

  static Uri _normalizeBaseUri(Uri uri) {
    final normalizedPath = uri.path.replaceAll(RegExp(r'/+$'), '');
    return uri.replace(path: normalizedPath);
  }

  static String? _trimOrNull(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
