import 'dart:convert';

import 'package:meta/meta.dart';

import '../../core.dart';
import '../services/auth/auth_models.dart';
import '../services/auth/auth_oidc_models.dart';
import '../services/auth/auth_service.dart';
import '../services/auth/pkce.dart';
import 'fake_service_controller.dart';

/// Deterministic Sign-In OAuth + OIDC test fixtures matching live YouVersion
/// Sign-In discovery, JWKS, and token schemas.
@immutable
abstract final class YouVersionAuthFixtures {
  /// Default non-secret client ID (`appKey`) embedded in [sampleIdToken].
  static const String sampleClientId = 'test-app-key';

  /// Default OIDC nonce embedded in [sampleIdToken].
  static const String sampleNonce = 'test-nonce';

  /// Live-matched OIDC discovery metadata fixture.
  static final YouVersionOidcConfiguration oidcConfiguration =
      YouVersionOidcConfiguration(
        issuer: YouVersionIdTokenClaims.defaultIssuer,
        authorizationEndpoint: 'https://login.youversion.com/auth/authorize',
        tokenEndpoint: 'https://login.youversion.com/auth/token',
        jwksUri: 'https://api.youversion.com/.well-known/jwks.json',
        responseTypesSupported: const <String>['code'],
        idTokenSigningAlgValuesSupported: const <String>['RS256'],
      );

  /// Public JWKS fixture containing the key ID matched by [sampleIdToken].
  static final YouVersionJwks jwks = YouVersionJwks(
    keys: const <YouVersionJwk>[
      YouVersionJwk(
        kty: 'RSA',
        kid: 'yv-test-kid-1',
        use: 'sig',
        alg: 'RS256',
        n: '0vx7agoebGcQSuuPiLJXZptN9nndrQmbXEps2aiAFbWhM78LhWx4cbbfAAtVT86zwu1RK7aPFFxuhDR1L6tSoc_BJECPebWKRXjBZCiFV4n3oknjhMstn64tZ_2W-5JsGY4Hc5n9yBXArwl93lqt7_RN5w6Cf0h4QyQ5v-65YGjQR0_FDW2QvzqY368QQMicAtaSqzs8KJZgnYb9c7d0zgdAZHzu6qMQvRL5hajrn1n91CbOpbISD08qNLyrdkt-bFTWhAI4vMQFh6WeZu0fM4lFd2NcRwr3XPksINHaQ-G_xBniIqbw0Ls1jF44-csFCur-kEgU8awapJzKnqDKgw',
        e: 'AQAB',
      ),
    ],
  );

  /// Structurally valid `id_token` test JWT (`sig` segment is a placeholder).
  static final String sampleIdToken = encodeUnsignedTestJwt(
    header: const <String, Object?>{
      'alg': 'RS256',
      'kid': 'yv-test-kid-1',
      'typ': 'JWT',
    },
    payload: const <String, Object?>{
      'yvp_id': 'yvp-user-123',
      'sub': 'yvp-user-123',
      'iss': YouVersionIdTokenClaims.defaultIssuer,
      'aud': sampleClientId,
      'exp': 2524608000,
      'iat': 1735689600,
      'nonce': sampleNonce,
      'jti': 'jti-test-1',
      'email': 'reader@example.com',
      'name': 'Test Reader',
      'profile_picture': 'https://cdn.youversion.com/avatars/sample.png',
    },
  );

  /// Token response returned by `exchangeAuthorizationCode`.
  static final YouVersionTokenResponse tokenResponse = YouVersionTokenResponse(
    accessToken: 'fake_access_token_sample',
    tokenType: 'Bearer',
    expiresIn: 3599,
    refreshToken: 'fake_refresh_token_sample',
    idToken: sampleIdToken,
    scope: 'openid profile email',
  );

  /// Token response returned by `refreshToken`.
  static final YouVersionTokenResponse refreshedTokenResponse =
      YouVersionTokenResponse(
        accessToken: 'fake_refreshed_access_token',
        tokenType: 'Bearer',
        expiresIn: 3599,
        refreshToken: 'fake_rotated_refresh_token',
        idToken: sampleIdToken,
        scope: 'openid profile email',
      );

  /// Encodes a test compact JWS (`header.payload.signature`) for claim tests.
  static String encodeUnsignedTestJwt({
    required Map<String, Object?> header,
    required Map<String, Object?> payload,
    String signatureSegment = 'test-signature',
  }) {
    final encodedHeader = YouVersionPkce.base64UrlUnpadded(
      utf8.encode(jsonEncode(header)),
    );
    final encodedPayload = YouVersionPkce.base64UrlUnpadded(
      utf8.encode(jsonEncode(payload)),
    );
    return '$encodedHeader.$encodedPayload.$signatureSegment';
  }
}

/// Stateful in-memory fake for [AuthNanoService].
final class FakeAuthNanoService implements AuthNanoService {
  /// Creates a [FakeAuthNanoService] backed by [controller].
  FakeAuthNanoService(
    this.controller, {
    Uri? baseUri,
    this.defaultClientId = YouVersionAuthFixtures.sampleClientId,
    YouVersionTokenResponse? tokenResponse,
    YouVersionTokenResponse? refreshedTokenResponse,
    YouVersionOidcConfiguration? oidcConfiguration,
    YouVersionJwks? jwks,
  }) : baseUri = baseUri ?? YouVersionEnvironment.sandbox.baseUri,
       tokenResponse = tokenResponse ?? YouVersionAuthFixtures.tokenResponse,
       refreshedTokenResponse =
           refreshedTokenResponse ??
           YouVersionAuthFixtures.refreshedTokenResponse,
       oidcConfiguration =
           oidcConfiguration ?? YouVersionAuthFixtures.oidcConfiguration,
       jwks = jwks ?? YouVersionAuthFixtures.jwks;

  final FakeYouVersionController controller;
  final Uri baseUri;
  final String defaultClientId;

  YouVersionTokenResponse tokenResponse;
  YouVersionTokenResponse refreshedTokenResponse;
  YouVersionOidcConfiguration oidcConfiguration;
  YouVersionJwks jwks;

  @override
  YouVersionServiceDescriptor get descriptor =>
      HttpAuthNanoService.serviceDescriptor;

  @override
  Uri buildAuthorizeUri(
    YouVersionAuthorizeRequest request, {
    String? clientId,
  }) {
    final effective = (clientId ?? defaultClientId).trim();
    return _joinPath(
      '/auth/authorize',
      request.toQueryParameters(clientId: effective),
    );
  }

  @override
  Uri buildCallbackReplayUri({required String state}) {
    YouVersionPkce.validateState(state);
    return _joinPath('/auth/callback', <String, Object?>{'state': state});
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
  }) => controller.trace(
    descriptor.id,
    'exchangeAuthorizationCode',
    () => tokenResponse,
    arguments: <String, Object?>{
      'redirectUri': redirectUri.toString(),
      'clientId': clientId ?? defaultClientId,
      'hasCode': code.trim().isNotEmpty,
      'hasCodeVerifier': codeVerifier.trim().isNotEmpty,
    },
  );

  @override
  Future<YouVersionTokenResponse> refreshToken({
    required String refreshToken,
    String? clientId,
    Set<YouVersionOAuthScope>? scopes,
  }) => controller.trace(
    descriptor.id,
    'refreshToken',
    () => refreshedTokenResponse,
    arguments: <String, Object?>{
      'clientId': clientId ?? defaultClientId,
      'hasRefreshToken': refreshToken.trim().isNotEmpty,
      if (scopes != null)
        'scopes': <String>[for (final s in scopes) s.wireValue],
    },
  );

  @override
  Future<YouVersionOidcConfiguration> getOidcConfiguration() => controller
      .trace(descriptor.id, 'getOidcConfiguration', () => oidcConfiguration);

  @override
  Future<YouVersionJwks> getJwks({Uri? jwksUri}) => controller.trace(
    descriptor.id,
    'getJwks',
    () => jwks,
    arguments: <String, Object?>{
      if (jwksUri != null) 'jwksUri': jwksUri.toString(),
    },
  );

  Uri _joinPath(String path, Map<String, Object?> params) {
    final normalizedBase = baseUri.path.replaceAll(RegExp(r'/+$'), '');
    final flattened = <String, Object>{
      for (final e in params.entries)
        if (e.value != null)
          e.key: e.value is Iterable<Object?>
              ? <String>[for (final v in e.value as Iterable<Object?>) '$v']
              : e.value.toString(),
    };
    return baseUri.replace(
      path: '$normalizedBase$path',
      queryParameters: flattened.isEmpty ? null : flattened,
    );
  }
}
