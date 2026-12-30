part of '../youversion_contract.dart';

/// Exchanges a Hop 2 Sign-In authorization code and PKCE verifier for tokens
/// (`POST /auth/token`).
@immutable
final class ExchangeAuthCodeIntent extends YouVersionIntent {
  /// Creates an authorization-code exchange intent.
  const ExchangeAuthCodeIntent({
    required this.code,
    required this.redirectUri,
    required this.codeVerifier,
    this.clientId,
  });

  /// Short-lived authorization code returned on Hop 2 redirect.
  final String code;

  /// Exact callback URI used in `GET /auth/authorize`.
  final String redirectUri;

  /// Secret PKCE verifier corresponding to `code_challenge`.
  final String codeVerifier;

  /// Optional client ID override (`appKey`).
  final String? clientId;

  @override
  String toString() =>
      'ExchangeAuthCodeIntent(redirectUri: $redirectUri, '
      'hasCode: ${code.isNotEmpty}, '
      'hasCodeVerifier: ${codeVerifier.isNotEmpty}, '
      'hasClientId: ${clientId?.isNotEmpty == true})';
}

/// Refreshes an active Sign-In token pair (`POST /auth/token`).
@immutable
final class RefreshAuthTokenIntent extends YouVersionIntent {
  /// Creates a refresh-token exchange intent.
  const RefreshAuthTokenIntent({
    required this.refreshToken,
    this.clientId,
    this.scopes,
  });

  /// Refresh token obtained from a previous token response.
  final String refreshToken;

  /// Optional client ID override (`appKey`).
  final String? clientId;

  /// Optional narrowed wire scopes (e.g. `['openid', 'profile']`).
  final List<String>? scopes;

  @override
  String toString() =>
      'RefreshAuthTokenIntent(hasRefreshToken: ${refreshToken.isNotEmpty}, '
      'hasClientId: ${clientId?.isNotEmpty == true}, scopes: $scopes)';
}

/// Fetches OpenID Connect discovery metadata
/// (`GET /.well-known/openid-configuration`).
@immutable
final class GetOidcConfigurationIntent extends YouVersionIntent {
  /// Creates an OIDC discovery metadata intent.
  const GetOidcConfigurationIntent();
}

/// Fetches public JSON Web Keys for `id_token` `RS256` signature verification
/// (`GET /.well-known/jwks.json` or custom [jwksUri]).
@immutable
final class GetJwksIntent extends YouVersionIntent {
  /// Creates a JWKS fetch intent.
  const GetJwksIntent({this.jwksUri});

  /// Optional override JWKS endpoint URI from OIDC discovery.
  final String? jwksUri;
}
