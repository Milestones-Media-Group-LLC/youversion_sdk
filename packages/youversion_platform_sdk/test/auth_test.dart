import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:youversion_platform_sdk/auth.dart';
import 'package:youversion_platform_sdk/core.dart';
import 'package:youversion_platform_sdk/testing.dart';

String _hex(List<int> bytes) =>
    <String>[for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();

void main() {
  group('YouVersionPkce & pure-Dart SHA-256', () {
    test('matches FIPS 180-4 SHA-256 test vectors', () {
      expect(
        _hex(YouVersionPkce.sha256Bytes(utf8.encode(''))),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        _hex(YouVersionPkce.sha256Bytes(utf8.encode('abc'))),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        _hex(
          YouVersionPkce.sha256Bytes(
            utf8.encode(
              'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq',
            ),
          ),
        ),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });

    test('matches official RFC 7636 Appendix B PKCE S256 test vector', () {
      const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
      expect(
        YouVersionPkce.deriveChallenge(verifier),
        'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
      );
    });

    test(
      'generates PKCE pairs, state, and nonce while enforcing 256 UTF-8 byte state limit',
      () {
        final pair = YouVersionPkce.generatePair(random: Random(42));
        expect(pair.codeChallengeMethod, 'S256');
        expect(
          pair.codeChallenge,
          YouVersionPkce.deriveChallenge(pair.codeVerifier),
        );
        expect(pair.toString(), isNot(contains(pair.codeVerifier)));

        final state = YouVersionPkce.generateState(random: Random(7));
        expect(utf8.encode(state).length, lessThanOrEqualTo(256));
        final nonce = YouVersionPkce.generateNonce(random: Random(9));
        expect(nonce.length, greaterThanOrEqualTo(22));

        expect(() => YouVersionPkce.validateState('a' * 256), returnsNormally);
        expect(
          () => YouVersionPkce.validateState('a' * 257),
          throwsArgumentError,
        );
        expect(
          () => YouVersionPkce.validateState('\u{1F64F}' * 64),
          returnsNormally,
        );
        expect(
          () => YouVersionPkce.validateState('\u{1F64F}' * 65),
          throwsArgumentError,
        );
        expect(() => YouVersionPkce.validateState(''), throwsArgumentError);
        expect(
          () => YouVersionPkce.deriveChallenge('short'),
          throwsArgumentError,
        );
      },
    );
  });

  group('YouVersionAuthorizeRequest & two-hop callback parser', () {
    test('builds authorize and callback replay URIs with scoped params', () {
      final transport = HttpYouVersionTransport(
        config: YouVersionClientConfig.production(appKey: 'yv-public-client'),
      );
      final auth = HttpAuthNanoService(transport);

      final authUri = auth.buildAuthorizeUri(
        YouVersionAuthorizeRequest(
          redirectUri: Uri.parse('https://app.example.com/auth/youversion'),
          state: 'state-123',
          nonce: 'nonce-456',
          codeChallenge: 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
          scopes: const <YouVersionOAuthScope>{
            YouVersionOAuthScope.profile,
            YouVersionOAuthScope.readNotes,
          },
          requestedPermissions: const <YouVersionDataPermission>{
            YouVersionDataPermission.highlights,
          },
          requireUserInteraction: true,
        ),
      );

      expect(authUri.origin, 'https://api.youversion.com');
      expect(authUri.path, '/auth/authorize');
      expect(authUri.queryParameters['response_type'], 'code');
      expect(authUri.queryParameters['client_id'], 'yv-public-client');
      expect(
        authUri.queryParameters['redirect_uri'],
        'https://app.example.com/auth/youversion',
      );
      expect(authUri.queryParameters['scope'], 'openid profile read_notes');
      expect(authUri.queryParameters['nonce'], 'nonce-456');
      expect(authUri.queryParameters['state'], 'state-123');
      expect(
        authUri.queryParameters['code_challenge'],
        'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM',
      );
      expect(authUri.queryParameters['code_challenge_method'], 'S256');
      expect(
        authUri.queryParametersAll['requested_permissions[]'],
        const <String>['highlights'],
      );
      expect(authUri.queryParameters['require_user_interaction'], 'true');

      final replayUri = auth.buildCallbackReplayUri(state: 'state-123');
      expect(replayUri.path, '/auth/callback');
      expect(replayUri.queryParameters['state'], 'state-123');

      expect(
        () => auth.buildCallbackReplayUri(state: 's' * 257),
        throwsArgumentError,
      );
    });

    test('parses all five sealed callback outcomes accurately', () {
      final transport = HttpYouVersionTransport(
        config: YouVersionClientConfig.production(appKey: 'yv-client'),
      );
      final auth = HttpAuthNanoService(transport);

      // Hop 1: state-only redirect with comma-separated granted_permissions
      final hop1 = auth.parseCallbackUri(
        Uri.parse(
          'https://app.example.com/cb?state=s1&granted_permissions=highlights,highlights',
        ),
        expectedState: 's1',
      );
      expect(hop1, isA<YouVersionAuthStateCallback>());
      final stateCb = hop1 as YouVersionAuthStateCallback;
      expect(stateCb.state, 's1');
      expect(stateCb.grantedPermissions, const <String>['highlights']);

      // Hop 2: code + state redirect, redacted toString
      const secretCode = 'secret-auth-code-999';
      final hop2 = auth.parseCallbackUri(
        Uri.parse('https://app.example.com/cb?code=$secretCode&state=s1'),
        expectedState: 's1',
      );
      expect(hop2, isA<YouVersionAuthCodeCallback>());
      final codeCb = hop2 as YouVersionAuthCodeCallback;
      expect(codeCb.code, secretCode);
      expect(codeCb.state, 's1');
      expect(codeCb.toString(), isNot(contains(secretCode)));

      // Error callback
      final errCb = auth.parseCallbackUri(
        Uri.parse(
          'https://app.example.com/cb?error=access_denied&error_description=User+denied&state=s1',
        ),
        expectedState: 's1',
      );
      expect(
        errCb,
        const YouVersionAuthErrorCallback(
          error: 'access_denied',
          errorDescription: 'User denied',
          state: 's1',
        ),
      );

      // CSRF state mismatch
      final mismatch = auth.parseCallbackUri(
        Uri.parse('https://app.example.com/cb?code=abc&state=tampered'),
        expectedState: 's1',
      );
      expect(mismatch, isA<YouVersionAuthStateMismatchCallback>());
      final mismatchCb = mismatch as YouVersionAuthStateMismatchCallback;
      expect(mismatchCb.expectedState, 's1');
      expect(mismatchCb.actualState, 'tampered');
      expect(mismatchCb.uri.queryParameters['code'], '<redacted>');

      // Unknown callback
      final unknown = auth.parseCallbackUri(
        Uri.parse('https://app.example.com/cb?foo=bar'),
      );
      expect(unknown, isA<YouVersionAuthUnknownCallback>());
    });
  });

  group('HttpAuthNanoService token, discovery, JWKS & OIDC claims', () {
    test(
      'exchanges code and refreshes token via form-urlencoded without leaking app/bearer headers',
      () async {
        final captured = <http.Request>[];
        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(
            appKey: 'yv-client-123',
            appId: 'yv-app-id-456',
            bearerToken: 'stale-bearer-should-not-be-sent',
          ),
          httpClient: MockClient((request) async {
            captured.add(request);
            if (request.url.path == '/auth/token') {
              final form = Uri.splitQueryString(request.body);
              if (form['grant_type'] == 'authorization_code') {
                return http.Response(
                  jsonEncode(<String, Object?>{
                    'access_token': 'at-jwt-secret-1',
                    'token_type': 'Bearer',
                    'expires_in': '3599',
                    'refresh_token': 'rt-secret-1',
                    'id_token': YouVersionAuthFixtures.sampleIdToken,
                    'scope': 'openid profile',
                  }),
                  200,
                );
              }
              return http.Response(
                jsonEncode(<String, Object?>{
                  'access_token': 'at-jwt-secret-2',
                  'token_type': 'Bearer',
                  'expires_in': 3599,
                  'refresh_token': 'rt-secret-2',
                  'scope': 'openid',
                }),
                200,
              );
            }
            return http.Response('{}', 404);
          }),
        );
        final auth = HttpAuthNanoService(transport);

        final tokens = await auth.exchangeAuthorizationCode(
          code: 'auth-code-1',
          redirectUri: Uri.parse('https://app.example.com/cb'),
          codeVerifier: 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk',
        );

        expect(tokens.accessToken, 'at-jwt-secret-1');
        expect(tokens.expiresIn, 3599);
        expect(tokens.scopes, const <String>['openid', 'profile']);
        expect(tokens.toString(), isNot(contains('at-jwt-secret-1')));
        expect(tokens.toString(), isNot(contains('rt-secret-1')));
        expect(tokens.toString(), contains('hasAccessToken: true'));

        final exReq = captured.single;
        expect(exReq.method, 'POST');
        expect(exReq.url.path, '/auth/token');
        expect(
          exReq.headers['content-type'],
          contains('application/x-www-form-urlencoded'),
        );
        expect(exReq.headers.containsKey('x-yvp-app-key'), isFalse);
        expect(exReq.headers.containsKey('x-yvp-app-id'), isFalse);
        expect(exReq.headers.containsKey('authorization'), isFalse);
        final exForm = Uri.splitQueryString(exReq.body);
        expect(exForm['grant_type'], 'authorization_code');
        expect(exForm['client_id'], 'yv-client-123');
        expect(exForm['code'], 'auth-code-1');

        final refreshed = await auth.refreshToken(
          refreshToken: 'rt-secret-1',
          scopes: const <YouVersionOAuthScope>{YouVersionOAuthScope.openid},
        );
        expect(refreshed.accessToken, 'at-jwt-secret-2');
        final rfReq = captured.last;
        expect(rfReq.headers.containsKey('authorization'), isFalse);
        final rfForm = Uri.splitQueryString(rfReq.body);
        expect(rfForm['grant_type'], 'refresh_token');
        expect(rfForm['refresh_token'], 'rt-secret-1');
        expect(rfForm['scope'], 'openid');
      },
    );

    test(
      'surfaces 400 invalid_grant as YouVersionValidationException',
      () async {
        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'yv-client'),
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode(<String, Object?>{
                'error': 'invalid_grant',
                'error_description': 'Authorization code expired',
              }),
              400,
            ),
          ),
        );
        final auth = HttpAuthNanoService(transport);

        await expectLater(
          () => auth.exchangeAuthorizationCode(
            code: 'expired-code',
            redirectUri: Uri.parse('https://app.example.com/cb'),
            codeVerifier: 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk',
          ),
          throwsA(
            isA<YouVersionValidationException>()
                .having((e) => e.statusCode, 'statusCode', 400)
                .having((e) => e.code, 'code', 'invalid_grant')
                .having(
                  (e) => e.message,
                  'message',
                  'Authorization code expired',
                ),
          ),
        );
      },
    );

    test(
      'fetches OIDC discovery and JWKS without appKey/bearer headers',
      () async {
        final requests = <http.Request>[];
        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(
            appKey: 'yv-client',
            bearerToken: 'user-bearer',
          ),
          httpClient: MockClient((request) async {
            requests.add(request);
            if (request.url.path == '/.well-known/openid-configuration') {
              return http.Response(
                jsonEncode(YouVersionAuthFixtures.oidcConfiguration.toJson()),
                200,
              );
            }
            if (request.url.path == '/.well-known/jwks.json') {
              return http.Response(
                jsonEncode(YouVersionAuthFixtures.jwks.toJson()),
                200,
              );
            }
            return http.Response('{}', 404);
          }),
        );
        final auth = HttpAuthNanoService(transport);

        final discovery = await auth.getOidcConfiguration();
        expect(discovery.issuer, 'https://api.youversion.com/auth/token');
        expect(
          discovery.jwksUri,
          'https://api.youversion.com/.well-known/jwks.json',
        );
        expect(discovery.idTokenSigningAlgValuesSupported, const <String>[
          'RS256',
        ]);

        final jwks = await auth.getJwks(jwksUri: Uri.parse(discovery.jwksUri));
        expect(jwks.keyById('yv-test-kid-1')?.kty, 'RSA');
        expect(jwks.keyById('missing'), isNull);

        for (final req in requests) {
          expect(req.headers.containsKey('x-yvp-app-key'), isFalse);
          expect(req.headers.containsKey('authorization'), isFalse);
        }
      },
    );

    test('decodes unverified ID token and validates OIDC claims cleanly', () {
      final claims = YouVersionIdTokenClaims.decodeUnverified(
        YouVersionAuthFixtures.sampleIdToken,
      );
      expect(claims.stableUserId, 'yvp-user-123');
      expect(claims.email, 'reader@example.com');
      expect(claims.toString(), isNot(contains('reader@example.com')));

      final valid = claims.validateClaims(
        expectedAudience: YouVersionAuthFixtures.sampleClientId,
        expectedNonce: YouVersionAuthFixtures.sampleNonce,
        now: DateTime.fromMillisecondsSinceEpoch(
          1735689700 * 1000,
          isUtc: true,
        ),
      );
      expect(valid, const YouVersionIdTokenClaimsValid());

      // Expired and mismatched audience/nonce + list aud support
      final badJwt = YouVersionAuthFixtures.encodeUnsignedTestJwt(
        header: const <String, Object?>{'alg': 'HS256', 'typ': 'JWT'},
        payload: const <String, Object?>{
          'sub': 'sub-fallback-id',
          'iss': 'https://evil.example.com',
          'aud': <String>['other-client'],
          'exp': 1000,
          'iat': 9999999999,
          'nonce': 'wrong-nonce',
        },
      );
      final badClaims = YouVersionIdTokenClaims.decodeUnverified(badJwt);
      expect(badClaims.stableUserId, 'sub-fallback-id');

      final invalid = badClaims.validateClaims(
        expectedAudience: 'expected-client',
        expectedNonce: 'expected-nonce',
        now: DateTime.fromMillisecondsSinceEpoch(
          1735689700 * 1000,
          isUtc: true,
        ),
      );
      expect(invalid, isA<YouVersionIdTokenClaimsInvalid>());
      final reasons = (invalid as YouVersionIdTokenClaimsInvalid).reasons;
      expect(reasons.length, greaterThanOrEqualTo(5));

      expect(
        () => YouVersionIdTokenClaims.decodeUnverified('not.a.valid.jwt'),
        throwsFormatException,
      );
    });

    test(
      'redacts code, code_verifier, id_token, and client_secret in URIs',
      () {
        final dirty = Uri.parse(
          'https://app.example.com/cb?code=sec1&code_verifier=sec2'
          '&id_token=sec3&client_secret=sec4&state=public-state',
        );
        final clean = YouVersionApiException.sanitizeUri(dirty);
        expect(clean.queryParameters['code'], '<redacted>');
        expect(clean.queryParameters['code_verifier'], '<redacted>');
        expect(clean.queryParameters['id_token'], '<redacted>');
        expect(clean.queryParameters['client_secret'], '<redacted>');
        expect(clean.queryParameters['state'], 'public-state');

        final cleanMsg = YouVersionApiException.sanitizeMessage(
          'GET https://app.example.com/cb?code=sec1&code_verifier=sec2 failed',
        );
        expect(cleanMsg, isNot(contains('sec1')));
        expect(cleanMsg, isNot(contains('sec2')));
      },
    );
  });
}
