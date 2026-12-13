import 'dart:convert';

import '../../core/json_parsers.dart';
import '../../core/nano_service.dart';
import '../../core/youversion_exception.dart';
import '../../core/youversion_transport.dart';
import 'auth_models.dart';
import 'auth_oidc_models.dart';
import 'pkce.dart';

/// L1 Nano-Service interface for YouVersion Platform OAuth 2.0 + OIDC PKCE
/// Sign-In flows (`https://developers.youversion.com/sign-in-apis`).
abstract interface class AuthNanoService implements YouVersionNanoService {
  /// Builds the `GET /auth/authorize` URI initiating the two-hop PKCE flow.
  Uri buildAuthorizeUri(YouVersionAuthorizeRequest request, {String? clientId});

  /// Builds the `GET /auth/callback?state=<state>` Hop 2 replay URI triggered
  /// after Hop 1 delivers `state` (and optional `granted_permissions`).
  Uri buildCallbackReplayUri({required String state});

  /// Parses an incoming redirect URI from either Hop 1 or Hop 2 into its
  /// corresponding sealed [YouVersionAuthCallbackResult].
  YouVersionAuthCallbackResult parseCallbackUri(
    Uri callbackUri, {
    String? expectedState,
  });

  /// `POST /auth/token` — Exchanges a Hop 2 authorization [code] and PKCE
  /// [codeVerifier] for OAuth + OIDC tokens.
  Future<YouVersionTokenResponse> exchangeAuthorizationCode({
    required String code,
    required Uri redirectUri,
    required String codeVerifier,
    String? clientId,
  });

  /// `POST /auth/token` — Exchanges a [refreshToken] for fresh tokens.
  Future<YouVersionTokenResponse> refreshToken({
    required String refreshToken,
    String? clientId,
    Set<YouVersionOAuthScope>? scopes,
  });

  /// `GET /.well-known/openid-configuration` — Fetches YouVersion's OIDC
  /// discovery metadata.
  Future<YouVersionOidcConfiguration> getOidcConfiguration();

  /// `GET /.well-known/jwks.json` — Fetches YouVersion's public JWKS keys for
  /// verifying `id_token` `RS256` signatures.
  Future<YouVersionJwks> getJwks({Uri? jwksUri});
}

/// Default HTTP implementation of [AuthNanoService].
final class HttpAuthNanoService implements AuthNanoService {
  /// Creates an [HttpAuthNanoService] bound to a [YouVersionTransport].
  const HttpAuthNanoService(this._transport);

  /// Canonical nano-service descriptor.
  static final YouVersionServiceDescriptor serviceDescriptor =
      YouVersionServiceDescriptor(
        id: 'youversion.service.auth',
        resourceGroup: 'auth',
        version: '1.0.0',
        authRequirement: YouVersionAuthRequirement.publicOrToken,
        endpoints: const <String>[
          'GET /auth/authorize',
          'GET /auth/callback',
          'POST /auth/token',
          'GET /.well-known/openid-configuration',
          'GET /.well-known/jwks.json',
        ],
        capabilities: const <String>[
          'pkce_authorize_uri',
          'two_hop_callback',
          'token_exchange',
          'token_refresh',
          'oidc_discovery',
          'jwks',
        ],
      );

  final YouVersionTransport _transport;

  @override
  YouVersionServiceDescriptor get descriptor => serviceDescriptor;

  @override
  Uri buildAuthorizeUri(
    YouVersionAuthorizeRequest request, {
    String? clientId,
  }) {
    final effectiveClientId = _resolveClientId(clientId);
    return _transport.buildUri(
      '/auth/authorize',
      queryParameters: request.toQueryParameters(clientId: effectiveClientId),
    );
  }

  @override
  Uri buildCallbackReplayUri({required String state}) {
    YouVersionPkce.validateState(state);
    return _transport.buildUri(
      '/auth/callback',
      queryParameters: <String, Object?>{'state': state},
    );
  }

  @override
  YouVersionAuthCallbackResult parseCallbackUri(
    Uri callbackUri, {
    String? expectedState,
  }) => YouVersionAuthCallbackResult.fromUri(
    callbackUri,
    expectedState: expectedState,
  );

  @override
  Future<YouVersionTokenResponse> exchangeAuthorizationCode({
    required String code,
    required Uri redirectUri,
    required String codeVerifier,
    String? clientId,
  }) {
    final trimmedCode = _requireNonBlank(code, 'code');
    final trimmedVerifier = _requireNonBlank(codeVerifier, 'codeVerifier');
    final effectiveClientId = _resolveClientId(clientId);
    return _postTokenForm(<String, String>{
      'grant_type': 'authorization_code',
      'code': trimmedCode,
      'redirect_uri': redirectUri.toString(),
      'client_id': effectiveClientId,
      'code_verifier': trimmedVerifier,
    });
  }

  @override
  Future<YouVersionTokenResponse> refreshToken({
    required String refreshToken,
    String? clientId,
    Set<YouVersionOAuthScope>? scopes,
  }) {
    final trimmedRefresh = _requireNonBlank(refreshToken, 'refreshToken');
    final effectiveClientId = _resolveClientId(clientId);
    final orderedScopes = scopes == null || scopes.isEmpty
        ? null
        : <String>[
            for (final s in YouVersionOAuthScope.values)
              if (scopes.contains(s)) s.wireValue,
          ].join(' ');
    return _postTokenForm(<String, String>{
      'grant_type': 'refresh_token',
      'refresh_token': trimmedRefresh,
      'client_id': effectiveClientId,
      if (orderedScopes != null && orderedScopes.isNotEmpty)
        'scope': orderedScopes,
    });
  }

  @override
  Future<YouVersionOidcConfiguration> getOidcConfiguration() async {
    final json = await _transport.getJson(
      '/.well-known/openid-configuration',
      includeAuthHeaders: false,
      includeBearerToken: false,
    );
    return YouVersionOidcConfiguration.fromJson(json);
  }

  @override
  Future<YouVersionJwks> getJwks({Uri? jwksUri}) async {
    if (jwksUri == null) {
      final json = await _transport.getJson(
        '/.well-known/jwks.json',
        includeAuthHeaders: false,
        includeBearerToken: false,
      );
      return YouVersionJwks.fromJson(json);
    }
    if (!jwksUri.hasScheme || jwksUri.scheme.isEmpty) {
      throw ArgumentError.value(
        jwksUri,
        'jwksUri',
        'jwksUri must include a valid URI scheme.',
      );
    }
    final response = await _transport.sendRaw(
      method: 'GET',
      path: jwksUri.path,
      uriOverride: jwksUri,
      headers: const <String, String>{'accept': 'application/json'},
      followRedirects: true,
      includeAppKeyHeader: false,
      includeBearerToken: false,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw YouVersionApiException.fromResponse(
        response,
        method: 'GET',
        uri: jwksUri,
      );
    }
    return YouVersionJwks.fromJson(
      _decodeJson(response.body, response.statusCode, 'GET', jwksUri),
    );
  }

  Future<YouVersionTokenResponse> _postTokenForm(
    Map<String, String> formFields,
  ) async {
    final encodedBody = Uri(queryParameters: formFields).query;
    final uri = _transport.buildUri('/auth/token');
    final response = await _transport.sendRaw(
      method: 'POST',
      path: '/auth/token',
      headers: const <String, String>{
        'content-type': 'application/x-www-form-urlencoded',
        'accept': 'application/json',
      },
      body: encodedBody,
      followRedirects: false,
      includeAppKeyHeader: false,
      includeBearerToken: false,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw YouVersionApiException.fromResponse(
        response,
        method: 'POST',
        uri: uri,
      );
    }
    return YouVersionTokenResponse.fromJson(
      _decodeJson(response.body, response.statusCode, 'POST', uri),
    );
  }

  Map<String, Object?> _decodeJson(
    String rawBody,
    int statusCode,
    String method,
    Uri uri,
  ) {
    try {
      return asJsonMap(jsonDecode(rawBody), context: '$method ${uri.path}');
    } on FormatException catch (err) {
      throw YouVersionDecodingException(
        statusCode: statusCode,
        code: 'invalid_json',
        message: 'Failed to decode JSON response: ${err.message}',
        uri: YouVersionApiException.sanitizeUri(uri),
        method: method,
        responseBody: rawBody,
        cause: err,
      );
    }
  }

  String _resolveClientId(String? clientId) {
    final effective = (clientId ?? _transport.config.appKey)?.trim();
    if (effective == null || effective.isEmpty) {
      throw ArgumentError(
        'clientId or config.appKey is required for YouVersion Sign-In calls.',
        'clientId',
      );
    }
    return effective;
  }

  static String _requireNonBlank(String value, String name) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('$name must not be blank.', name);
    }
    return trimmed;
  }
}
