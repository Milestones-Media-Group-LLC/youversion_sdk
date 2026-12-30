import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';
import '../../core/youversion_exception.dart';
import 'pkce.dart';

/// Standard OAuth 2.0 / OIDC scopes accepted by YouVersion `/auth/authorize`.
///
/// Only these values are recognized by YouVersion's authorization server
/// (`openid` is always required); any other scope returns `400 invalid_scope`.
/// `read_notes` and `write_notes` are presented together on the consent screen.
enum YouVersionOAuthScope {
  openid('openid'),
  profile('profile'),
  email('email'),
  readNotes('read_notes'),
  writeNotes('write_notes');

  const YouVersionOAuthScope(this.wireValue);

  /// Space-delimited wire value transmitted in `scope`.
  final String wireValue;

  /// Parses [value] into a [YouVersionOAuthScope], or `null` if unknown.
  static YouVersionOAuthScope? tryFromWire(String value) {
    final normalized = value.trim();
    for (final scope in values) {
      if (scope.wireValue == normalized) return scope;
    }
    return null;
  }
}

/// Optional Bible-data permissions passed in `requested_permissions[]`.
///
/// Currently only `highlights` is valid here; never pass `highlights` in
/// `scope` and never pass `read_notes`/`write_notes` in `requested_permissions[]`.
enum YouVersionDataPermission {
  highlights('highlights');

  const YouVersionDataPermission(this.wireValue);

  /// Wire value transmitted in `requested_permissions[]`.
  final String wireValue;

  /// Parses [value] into a [YouVersionDataPermission], or `null` if unknown.
  static YouVersionDataPermission? tryFromWire(String value) {
    final normalized = value.trim();
    for (final perm in values) {
      if (perm.wireValue == normalized) return perm;
    }
    return null;
  }
}

/// Parameters for `GET /auth/authorize` starting YouVersion's PKCE OIDC flow.
@immutable
final class YouVersionAuthorizeRequest {
  /// Creates an authorization request, ensuring [YouVersionOAuthScope.openid]
  /// is always included and [state] obeys YouVersion's 256-UTF-8-byte cap.
  YouVersionAuthorizeRequest({
    required this.redirectUri,
    required this.state,
    required this.nonce,
    required this.codeChallenge,
    this.codeChallengeMethod = 'S256',
    Set<YouVersionOAuthScope> scopes = const <YouVersionOAuthScope>{
      YouVersionOAuthScope.openid,
    },
    Set<YouVersionDataPermission> requestedPermissions =
        const <YouVersionDataPermission>{},
    this.requireUserInteraction = false,
  }) : scopes = Set<YouVersionOAuthScope>.unmodifiable(<YouVersionOAuthScope>{
         YouVersionOAuthScope.openid,
         ...scopes,
       }),
       requestedPermissions = Set<YouVersionDataPermission>.unmodifiable(
         requestedPermissions,
       ) {
    if (!redirectUri.hasScheme || redirectUri.scheme.isEmpty) {
      throw ArgumentError.value(
        redirectUri,
        'redirectUri',
        'redirectUri must include an explicit URI scheme.',
      );
    }
    YouVersionPkce.validateState(state);
    if (nonce.trim().isEmpty) {
      throw ArgumentError.value(nonce, 'nonce', 'Nonce must not be empty.');
    }
    if (codeChallenge.trim().isEmpty) {
      throw ArgumentError.value(
        codeChallenge,
        'codeChallenge',
        'Code challenge must not be empty.',
      );
    }
    if (codeChallengeMethod != 'S256') {
      throw ArgumentError.value(
        codeChallengeMethod,
        'codeChallengeMethod',
        'Only S256 PKCE code challenges are supported.',
      );
    }
  }

  /// Exact registered callback URI (must match Developer Portal settings).
  final Uri redirectUri;

  /// Unique CSRF protection token (<= 256 UTF-8 bytes after URL decoding).
  final String state;

  /// Replay protection value embedded into the returned `id_token`.
  final String nonce;

  /// `S256` PKCE challenge derived from `code_verifier`.
  final String codeChallenge;

  /// PKCE challenge method (`S256`).
  final String codeChallengeMethod;

  /// OAuth scopes requested (`openid` is always included).
  final Set<YouVersionOAuthScope> scopes;

  /// Optional data permissions requested via `requested_permissions[]`.
  final Set<YouVersionDataPermission> requestedPermissions;

  /// Appends `require_user_interaction=true` (required on Android).
  final bool requireUserInteraction;

  /// Serializes this request into query parameters for `/auth/authorize`.
  Map<String, Object?> toQueryParameters({required String clientId}) {
    final trimmedId = clientId.trim();
    if (trimmedId.isEmpty) {
      throw ArgumentError.value(
        clientId,
        'clientId',
        'clientId (appKey) must not be empty.',
      );
    }
    final orderedScopes = <String>[
      for (final s in YouVersionOAuthScope.values)
        if (scopes.contains(s)) s.wireValue,
    ];
    final orderedPerms = <String>[
      for (final p in YouVersionDataPermission.values)
        if (requestedPermissions.contains(p)) p.wireValue,
    ];
    return <String, Object?>{
      'response_type': 'code',
      'client_id': trimmedId,
      'redirect_uri': redirectUri.toString(),
      'scope': orderedScopes.join(' '),
      'nonce': nonce,
      'state': state,
      'code_challenge': codeChallenge,
      'code_challenge_method': codeChallengeMethod,
      if (orderedPerms.isNotEmpty) 'requested_permissions[]': orderedPerms,
      if (requireUserInteraction) 'require_user_interaction': 'true',
    };
  }
}

/// Sealed result parsed from a redirect arriving at the app's `redirectUri`
/// during YouVersion's mandatory two-hop Sign-In callback flow.
///
/// Hop 1 (`303` from `/auth/authorize`) delivers only `state` (plus optional
/// comma-separated `granted_permissions`) as [YouVersionAuthStateCallback],
/// signaling the browser to navigate to `/auth/callback?state=<state>`.
/// Hop 2 (`302` from `/auth/callback`) delivers [YouVersionAuthCodeCallback].
@immutable
sealed class YouVersionAuthCallbackResult {
  const YouVersionAuthCallbackResult();

  /// Parses [callbackUri], optionally validating `state` against [expectedState].
  factory YouVersionAuthCallbackResult.fromUri(
    Uri callbackUri, {
    String? expectedState,
  }) {
    final params = callbackUri.queryParametersAll;
    final state = _trimToNull(callbackUri.queryParameters['state']);
    if (expectedState != null && state != expectedState) {
      return YouVersionAuthStateMismatchCallback(
        expectedState: expectedState,
        actualState: state,
        uri: YouVersionApiException.sanitizeUri(callbackUri),
      );
    }
    final error = _trimToNull(callbackUri.queryParameters['error']);
    final errorDescription = _trimToNull(
      callbackUri.queryParameters['error_description'],
    );
    if (error != null) {
      return YouVersionAuthErrorCallback(
        error: error,
        errorDescription: errorDescription,
        state: state,
      );
    }
    final granted = _splitCommaList(params['granted_permissions']);
    final code = _trimToNull(callbackUri.queryParameters['code']);
    if (code != null && state != null) {
      return YouVersionAuthCodeCallback(
        code: code,
        state: state,
        grantedPermissions: granted,
      );
    }
    if (state != null) {
      return YouVersionAuthStateCallback(
        state: state,
        grantedPermissions: granted,
      );
    }
    return YouVersionAuthUnknownCallback(
      uri: YouVersionApiException.sanitizeUri(callbackUri),
    );
  }

  static String? _trimToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _splitCommaList(List<String>? rawValues) {
    if (rawValues == null || rawValues.isEmpty) return const <String>[];
    final seen = <String>{};
    final out = <String>[];
    for (final entry in rawValues) {
      for (final part in entry.split(',')) {
        final trimmed = part.trim();
        if (trimmed.isNotEmpty && seen.add(trimmed)) out.add(trimmed);
      }
    }
    return out;
  }
}

/// Hop 1 callback (`state` + optional `granted_permissions`, no `code` yet).
///
/// Persist [grantedPermissions] locally because Hop 2 may omit this parameter,
/// then redirect the user's browser to `/auth/callback?state=<state>`.
@immutable
final class YouVersionAuthStateCallback extends YouVersionAuthCallbackResult {
  /// Creates a Hop 1 state-only callback outcome.
  YouVersionAuthStateCallback({
    required this.state,
    List<String> grantedPermissions = const <String>[],
  }) : grantedPermissions = List<String>.unmodifiable(grantedPermissions);

  /// Echoed CSRF `state` token to replay against `/auth/callback`.
  final String state;

  /// Comma-separated data permissions approved by the user (e.g. `highlights`).
  final List<String> grantedPermissions;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionAuthStateCallback &&
          runtimeType == other.runtimeType &&
          state == other.state &&
          listEquals(grantedPermissions, other.grantedPermissions);

  @override
  int get hashCode => Object.hash(state, hashList(grantedPermissions));
}

/// Hop 2 callback containing an authorization [code] ready for `/auth/token`.
@immutable
final class YouVersionAuthCodeCallback extends YouVersionAuthCallbackResult {
  /// Creates a Hop 2 authorization-code callback outcome.
  YouVersionAuthCodeCallback({
    required this.code,
    required this.state,
    List<String> grantedPermissions = const <String>[],
  }) : grantedPermissions = List<String>.unmodifiable(grantedPermissions);

  /// Short-lived single-use authorization code to exchange at `POST /auth/token`.
  final String code;

  /// Echoed CSRF `state` token.
  final String state;

  /// Granted permissions when forwarded on Hop 2 (often empty; capture Hop 1).
  final List<String> grantedPermissions;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionAuthCodeCallback &&
          runtimeType == other.runtimeType &&
          code == other.code &&
          state == other.state &&
          listEquals(grantedPermissions, other.grantedPermissions);

  @override
  int get hashCode => Object.hash(code, state, hashList(grantedPermissions));

  @override
  String toString() =>
      'YouVersionAuthCodeCallback(code: <redacted>, state: $state, '
      'grantedPermissions: $grantedPermissions)';
}

/// Authorization callback containing an OAuth `error` query parameter.
@immutable
final class YouVersionAuthErrorCallback extends YouVersionAuthCallbackResult {
  /// Creates an error callback outcome.
  const YouVersionAuthErrorCallback({
    required this.error,
    this.errorDescription,
    this.state,
  });

  /// Machine-readable OAuth error code (`access_denied`, `invalid_scope`, etc.).
  final String error;

  /// Optional human-readable error detail returned by YouVersion.
  final String? errorDescription;

  /// Echoed `state` parameter, when provided.
  final String? state;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionAuthErrorCallback &&
          runtimeType == other.runtimeType &&
          error == other.error &&
          errorDescription == other.errorDescription &&
          state == other.state;

  @override
  int get hashCode => Object.hash(error, errorDescription, state);
}

/// Callback rejected because `state` did not match the expected CSRF token.
@immutable
final class YouVersionAuthStateMismatchCallback
    extends YouVersionAuthCallbackResult {
  /// Creates a state-mismatch callback failure.
  const YouVersionAuthStateMismatchCallback({
    required this.expectedState,
    required this.actualState,
    required this.uri,
  });

  /// Locally stored `state` token sent in `/auth/authorize`.
  final String expectedState;

  /// `state` value present on the incoming redirect URI, or `null` if missing.
  final String? actualState;

  /// Credential-redacted callback URI.
  final Uri uri;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionAuthStateMismatchCallback &&
          runtimeType == other.runtimeType &&
          expectedState == other.expectedState &&
          actualState == other.actualState &&
          uri == other.uri;

  @override
  int get hashCode => Object.hash(expectedState, actualState, uri);
}

/// Fallback outcome when the callback URI omitted `state`, `code`, and `error`.
@immutable
final class YouVersionAuthUnknownCallback extends YouVersionAuthCallbackResult {
  /// Creates an unrecognized callback outcome holding the redacted [uri].
  const YouVersionAuthUnknownCallback({required this.uri});

  /// Credential-redacted callback URI.
  final Uri uri;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionAuthUnknownCallback &&
          runtimeType == other.runtimeType &&
          uri == other.uri;

  @override
  int get hashCode => uri.hashCode;
}

/// Token payload returned by `POST /auth/token`.
///
/// Security note: Do not persist these tokens in unencrypted browser storage
/// such as `localStorage`; prefer HttpOnly server cookies or OS secure storage.
@immutable
final class YouVersionTokenResponse {
  /// Creates a [YouVersionTokenResponse].
  const YouVersionTokenResponse({
    required this.accessToken,
    this.tokenType = 'Bearer',
    this.expiresIn,
    this.refreshToken,
    this.idToken,
    this.scope,
  });

  /// Parses a token response from JSON, accepting both integer and stringified
  /// integer values for `expires_in`.
  factory YouVersionTokenResponse.fromJson(Map<String, Object?> json) =>
      YouVersionTokenResponse(
        accessToken: readString(json, 'access_token'),
        tokenType: readNullableString(json, 'token_type') ?? 'Bearer',
        expiresIn: readNullableInt(json, 'expires_in'),
        refreshToken: readNullableString(json, 'refresh_token'),
        idToken: readNullableString(json, 'id_token'),
        scope: readNullableString(json, 'scope'),
      );

  /// Bearer access token (`at+JWT`) sent only in `Authorization: Bearer ...`.
  final String accessToken;

  /// Token type (typically `"Bearer"`).
  final String tokenType;

  /// Access token lifetime in seconds (typically ~3599s / 1 hour).
  final int? expiresIn;

  /// Refresh token for renewing an expired [accessToken].
  final String? refreshToken;

  /// Signed `RS256` OpenID Connect ID token (`id_token`).
  final String? idToken;

  /// Space-separated granted scopes returned by the token endpoint.
  final String? scope;

  /// Splits [scope] into an immutable list of scope strings.
  List<String> get scopes {
    final raw = scope?.trim();
    if (raw == null || raw.isEmpty) return const <String>[];
    return List<String>.unmodifiable(raw.split(RegExp(r'\s+')));
  }

  /// Serializes this response to a JSON map.
  Map<String, Object?> toJson() => <String, Object?>{
    'access_token': accessToken,
    'token_type': tokenType,
    if (expiresIn != null) 'expires_in': expiresIn,
    if (refreshToken != null) 'refresh_token': refreshToken,
    if (idToken != null) 'id_token': idToken,
    if (scope != null) 'scope': scope,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionTokenResponse &&
          runtimeType == other.runtimeType &&
          accessToken == other.accessToken &&
          tokenType == other.tokenType &&
          expiresIn == other.expiresIn &&
          refreshToken == other.refreshToken &&
          idToken == other.idToken &&
          scope == other.scope;

  @override
  int get hashCode => Object.hash(
    accessToken,
    tokenType,
    expiresIn,
    refreshToken,
    idToken,
    scope,
  );

  @override
  String toString() =>
      'YouVersionTokenResponse(tokenType: $tokenType, expiresIn: $expiresIn, '
      'hasAccessToken: ${accessToken.isNotEmpty}, '
      'hasRefreshToken: ${refreshToken?.isNotEmpty == true}, '
      'hasIdToken: ${idToken?.isNotEmpty == true}, scope: $scope)';
}
