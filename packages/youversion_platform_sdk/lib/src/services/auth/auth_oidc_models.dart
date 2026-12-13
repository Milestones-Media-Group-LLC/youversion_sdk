import 'dart:convert';

import 'package:meta/meta.dart';

import '../../core/json_parsers.dart';

/// OpenID Connect discovery metadata published at
/// `GET /.well-known/openid-configuration`.
@immutable
final class YouVersionOidcConfiguration {
  /// Creates an immutable [YouVersionOidcConfiguration].
  YouVersionOidcConfiguration({
    required this.issuer,
    required this.authorizationEndpoint,
    required this.tokenEndpoint,
    required this.jwksUri,
    List<String> responseTypesSupported = const <String>[],
    List<String> idTokenSigningAlgValuesSupported = const <String>[],
    List<String> scopesSupported = const <String>[],
    List<String> codeChallengeMethodsSupported = const <String>[],
  }) : responseTypesSupported = List<String>.unmodifiable(
         responseTypesSupported,
       ),
       idTokenSigningAlgValuesSupported = List<String>.unmodifiable(
         idTokenSigningAlgValuesSupported,
       ),
       scopesSupported = List<String>.unmodifiable(scopesSupported),
       codeChallengeMethodsSupported = List<String>.unmodifiable(
         codeChallengeMethodsSupported,
       );

  /// Parses an OIDC discovery document from JSON.
  factory YouVersionOidcConfiguration.fromJson(Map<String, Object?> json) =>
      YouVersionOidcConfiguration(
        issuer: readString(json, 'issuer'),
        authorizationEndpoint: readString(json, 'authorization_endpoint'),
        tokenEndpoint: readString(json, 'token_endpoint'),
        jwksUri: readString(json, 'jwks_uri'),
        responseTypesSupported: readStringList(
          json,
          'response_types_supported',
        ),
        idTokenSigningAlgValuesSupported: readStringList(
          json,
          'id_token_signing_alg_values_supported',
        ),
        scopesSupported: readStringList(json, 'scopes_supported'),
        codeChallengeMethodsSupported: readStringList(
          json,
          'code_challenge_methods_supported',
        ),
      );

  /// Canonical issuer identifier (e.g. `https://api.youversion.com/auth/token`).
  final String issuer;

  /// OAuth authorization endpoint URL.
  final String authorizationEndpoint;

  /// OAuth token endpoint URL.
  final String tokenEndpoint;

  /// JSON Web Key Set URL used to verify `RS256` ID tokens.
  final String jwksUri;

  final List<String> responseTypesSupported;
  final List<String> idTokenSigningAlgValuesSupported;
  final List<String> scopesSupported;
  final List<String> codeChallengeMethodsSupported;

  /// Serializes this discovery metadata to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'issuer': issuer,
    'authorization_endpoint': authorizationEndpoint,
    'token_endpoint': tokenEndpoint,
    'jwks_uri': jwksUri,
    if (responseTypesSupported.isNotEmpty)
      'response_types_supported': responseTypesSupported,
    if (idTokenSigningAlgValuesSupported.isNotEmpty)
      'id_token_signing_alg_values_supported': idTokenSigningAlgValuesSupported,
    if (scopesSupported.isNotEmpty) 'scopes_supported': scopesSupported,
    if (codeChallengeMethodsSupported.isNotEmpty)
      'code_challenge_methods_supported': codeChallengeMethodsSupported,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionOidcConfiguration &&
          runtimeType == other.runtimeType &&
          issuer == other.issuer &&
          authorizationEndpoint == other.authorizationEndpoint &&
          tokenEndpoint == other.tokenEndpoint &&
          jwksUri == other.jwksUri &&
          listEquals(responseTypesSupported, other.responseTypesSupported) &&
          listEquals(
            idTokenSigningAlgValuesSupported,
            other.idTokenSigningAlgValuesSupported,
          ) &&
          listEquals(scopesSupported, other.scopesSupported) &&
          listEquals(
            codeChallengeMethodsSupported,
            other.codeChallengeMethodsSupported,
          );

  @override
  int get hashCode => Object.hash(
    issuer,
    authorizationEndpoint,
    tokenEndpoint,
    jwksUri,
    hashList(responseTypesSupported),
    hashList(idTokenSigningAlgValuesSupported),
    hashList(scopesSupported),
    hashList(codeChallengeMethodsSupported),
  );
}

/// Public JSON Web Key returned inside `GET /.well-known/jwks.json`.
@immutable
final class YouVersionJwk {
  /// Creates an immutable [YouVersionJwk].
  const YouVersionJwk({
    required this.kty,
    this.kid,
    this.use,
    this.alg,
    this.n,
    this.e,
    this.crv,
    this.x,
    this.y,
  });

  /// Parses a JWK entry from JSON.
  factory YouVersionJwk.fromJson(Map<String, Object?> json) => YouVersionJwk(
    kty: readString(json, 'kty'),
    kid: readNullableString(json, 'kid'),
    use: readNullableString(json, 'use'),
    alg: readNullableString(json, 'alg'),
    n: readNullableString(json, 'n'),
    e: readNullableString(json, 'e'),
    crv: readNullableString(json, 'crv'),
    x: readNullableString(json, 'x'),
    y: readNullableString(json, 'y'),
  );

  final String kty;
  final String? kid;
  final String? use;
  final String? alg;
  final String? n;
  final String? e;
  final String? crv;
  final String? x;
  final String? y;

  /// Serializes this JWK entry to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'kty': kty,
    if (kid != null) 'kid': kid,
    if (use != null) 'use': use,
    if (alg != null) 'alg': alg,
    if (n != null) 'n': n,
    if (e != null) 'e': e,
    if (crv != null) 'crv': crv,
    if (x != null) 'x': x,
    if (y != null) 'y': y,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionJwk &&
          runtimeType == other.runtimeType &&
          kty == other.kty &&
          kid == other.kid &&
          use == other.use &&
          alg == other.alg &&
          n == other.n &&
          e == other.e &&
          crv == other.crv &&
          x == other.x &&
          y == other.y;

  @override
  int get hashCode => Object.hash(kty, kid, use, alg, n, e, crv, x, y);
}

/// JSON Web Key Set returned by `GET /.well-known/jwks.json`.
@immutable
final class YouVersionJwks {
  /// Creates an immutable [YouVersionJwks].
  YouVersionJwks({required List<YouVersionJwk> keys})
    : keys = List<YouVersionJwk>.unmodifiable(keys);

  /// Parses a JWKS document from JSON.
  factory YouVersionJwks.fromJson(Map<String, Object?> json) => YouVersionJwks(
    keys: readModelList<YouVersionJwk>(json, 'keys', YouVersionJwk.fromJson),
  );

  /// Public signing keys published by YouVersion.
  final List<YouVersionJwk> keys;

  /// Finds the first key matching [kid], or `null` if not found.
  YouVersionJwk? keyById(String kid) {
    for (final key in keys) {
      if (key.kid == kid) return key;
    }
    return null;
  }

  /// Serializes this JWKS document to JSON.
  Map<String, Object?> toJson() => <String, Object?>{
    'keys': <Map<String, Object?>>[for (final key in keys) key.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionJwks &&
          runtimeType == other.runtimeType &&
          listEquals(keys, other.keys);

  @override
  int get hashCode => hashList(keys);
}

/// Exhaustive sealed outcome of structural OIDC claim validation on a
/// decoded [YouVersionIdTokenClaims].
@immutable
sealed class YouVersionIdTokenValidationResult {
  const YouVersionIdTokenValidationResult();
}

/// Outcome indicating all validated OIDC claims (`alg`, `kid`, `iss`, `aud`,
/// `exp`, `iat`, `nonce`) matched expectations.
///
/// Callers must still verify the `RS256` signature against `getJwks()` before
/// trusting identity.
@immutable
final class YouVersionIdTokenClaimsValid
    extends YouVersionIdTokenValidationResult {
  /// Creates a valid claims outcome.
  const YouVersionIdTokenClaimsValid();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionIdTokenClaimsValid && runtimeType == other.runtimeType;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Outcome listing one or more failed OIDC claim assertions.
@immutable
final class YouVersionIdTokenClaimsInvalid
    extends YouVersionIdTokenValidationResult {
  /// Creates an invalid claims outcome with failure [reasons].
  YouVersionIdTokenClaimsInvalid(List<String> reasons)
    : reasons = List<String>.unmodifiable(reasons);

  /// Human-readable validation failures describing mismatched or expired claims.
  final List<String> reasons;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionIdTokenClaimsInvalid &&
          runtimeType == other.runtimeType &&
          listEquals(reasons, other.reasons);

  @override
  int get hashCode => hashList(reasons);
}

/// Decoded header metadata and claims from a YouVersion `id_token` JWT.
///
/// Important: [decodeUnverified] only parses the JWT header and payload without
/// verifying the `RS256` cryptographic signature. Always verify signatures
/// against [YouVersionJwks] before trusting user identity, and always key
/// user accounts on [stableUserId] (`yvp_id`), never on [email].
@immutable
final class YouVersionIdTokenClaims {
  /// Default OIDC `iss` value published by YouVersion discovery metadata.
  static const String defaultIssuer = 'https://api.youversion.com/auth/token';

  /// Creates an immutable [YouVersionIdTokenClaims].
  YouVersionIdTokenClaims({
    this.headerAlg,
    this.headerKid,
    this.headerTyp,
    this.yvpId,
    required this.sub,
    this.iss,
    List<String> audiences = const <String>[],
    this.exp,
    this.iat,
    this.nonce,
    this.jti,
    this.email,
    this.name,
    this.profilePicture,
    Map<String, Object?> rawClaims = const <String, Object?>{},
  }) : audiences = List<String>.unmodifiable(audiences),
       rawClaims = Map<String, Object?>.unmodifiable(rawClaims);

  /// Parses an unverified JWT string (`header.payload.signature`).
  ///
  /// Throws [FormatException] if [idToken] is not a structurally valid JWT.
  /// Signature verification is NOT performed by this method.
  factory YouVersionIdTokenClaims.decodeUnverified(String idToken) {
    final parts = idToken.trim().split('.');
    if (parts.length != 3 || parts.any((p) => p.isEmpty)) {
      throw const FormatException(
        'ID token must be a compact JWS with 3 dot-separated segments.',
      );
    }
    final header = _decodeSegmentMap(parts[0], 'JWT header');
    final payload = _decodeSegmentMap(parts[1], 'JWT payload');
    return YouVersionIdTokenClaims(
      headerAlg: readNullableString(header, 'alg'),
      headerKid: readNullableString(header, 'kid'),
      headerTyp: readNullableString(header, 'typ'),
      yvpId: readNullableString(payload, 'yvp_id'),
      sub: readString(payload, 'sub'),
      iss: readNullableString(payload, 'iss'),
      audiences: _readAudienceList(payload['aud']),
      exp: readNullableInt(payload, 'exp'),
      iat: readNullableInt(payload, 'iat'),
      nonce: readNullableString(payload, 'nonce'),
      jti: readNullableString(payload, 'jti'),
      email: readNullableString(payload, 'email'),
      name: readNullableString(payload, 'name'),
      profilePicture: readNullableString(payload, 'profile_picture'),
      rawClaims: payload,
    );
  }

  final String? headerAlg;
  final String? headerKid;
  final String? headerTyp;

  /// Canonical YouVersion user ID (`yvp_id`). Prefer [stableUserId] as key.
  final String? yvpId;

  /// Standard OIDC subject (`sub`, matching `yvp_id`).
  final String sub;

  final String? iss;
  final List<String> audiences;
  final int? exp;
  final int? iat;
  final String? nonce;
  final String? jti;
  final String? email;
  final String? name;
  final String? profilePicture;
  final Map<String, Object?> rawClaims;

  /// Primary stable YouVersion user identifier (`yvp_id`, falling back to `sub`).
  ///
  /// Never key application records on [email], which users may change.
  String get stableUserId {
    final id = yvpId?.trim();
    return (id != null && id.isNotEmpty) ? id : sub;
  }

  /// UTC expiration timestamp derived from [exp], if present.
  DateTime? get expiresAt => exp == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(exp! * 1000, isUtc: true);

  /// UTC issued-at timestamp derived from [iat], if present.
  DateTime? get issuedAt => iat == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(iat! * 1000, isUtc: true);

  /// Validates header metadata (`RS256`, `kid`) and standard OIDC claims
  /// (`iss`, `aud`, `exp`, `iat`, optional `nonce`).
  ///
  /// Callers must pair this with cryptographic `RS256` signature verification
  /// against [YouVersionJwks] before accepting the identity.
  YouVersionIdTokenValidationResult validateClaims({
    required String expectedAudience,
    String expectedIssuer = defaultIssuer,
    String? expectedNonce,
    DateTime? now,
    Duration clockSkew = const Duration(minutes: 2),
  }) {
    final reasons = <String>[];
    if (headerAlg != 'RS256') {
      reasons.add('Expected RS256 signing algorithm, got "$headerAlg".');
    }
    if (headerKid == null || headerKid!.trim().isEmpty) {
      reasons.add('Missing required JWT header "kid".');
    }
    if (iss != expectedIssuer) {
      reasons.add('Issuer mismatch: expected "$expectedIssuer", got "$iss".');
    }
    if (!audiences.contains(expectedAudience)) {
      reasons.add('Audience "$expectedAudience" not present in $audiences.');
    }
    final currentSec =
        (now ?? DateTime.now().toUtc()).millisecondsSinceEpoch ~/ 1000;
    final skewSec = clockSkew.inSeconds;
    if (exp == null) {
      reasons.add('Missing required expiration claim "exp".');
    } else if (currentSec > exp! + skewSec) {
      reasons.add('ID token expired at $exp (now $currentSec).');
    }
    if (iat != null && iat! > currentSec + skewSec) {
      reasons.add('ID token issued in the future: iat=$iat.');
    }
    if (expectedNonce != null && nonce != expectedNonce) {
      reasons.add('Nonce mismatch: expected "$expectedNonce", got "$nonce".');
    }
    return reasons.isEmpty
        ? const YouVersionIdTokenClaimsValid()
        : YouVersionIdTokenClaimsInvalid(reasons);
  }

  static Map<String, Object?> _decodeSegmentMap(String segment, String label) {
    final normalized = base64Url.normalize(segment);
    final decoded = utf8.decode(base64Url.decode(normalized));
    return asJsonMap(jsonDecode(decoded), context: label);
  }

  static List<String> _readAudienceList(Object? raw) {
    if (raw is String && raw.isNotEmpty) return <String>[raw];
    if (raw is List<Object?>) {
      return <String>[
        for (final item in raw)
          if (item != null && item.toString().isNotEmpty) item.toString(),
      ];
    }
    return const <String>[];
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is YouVersionIdTokenClaims &&
          runtimeType == other.runtimeType &&
          headerAlg == other.headerAlg &&
          headerKid == other.headerKid &&
          headerTyp == other.headerTyp &&
          yvpId == other.yvpId &&
          sub == other.sub &&
          iss == other.iss &&
          listEquals(audiences, other.audiences) &&
          exp == other.exp &&
          iat == other.iat &&
          nonce == other.nonce &&
          jti == other.jti &&
          email == other.email &&
          name == other.name &&
          profilePicture == other.profilePicture &&
          mapEquals(rawClaims, other.rawClaims);

  @override
  int get hashCode => Object.hash(
    headerAlg,
    headerKid,
    headerTyp,
    yvpId,
    sub,
    iss,
    hashList(audiences),
    exp,
    iat,
    nonce,
    jti,
    email,
    name,
    profilePicture,
    hashMap(rawClaims),
  );

  @override
  String toString() =>
      'YouVersionIdTokenClaims(stableUserId: $stableUserId, iss: $iss, '
      'headerKid: $headerKid)';
}
