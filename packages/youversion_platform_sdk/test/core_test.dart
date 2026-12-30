import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:youversion_platform_sdk/core.dart';

void main() {
  group('YouVersionClientConfig', () {
    test('provides production and sandbox defaults and normalizes baseUri', () {
      final prod = YouVersionClientConfig.production(appKey: 'key-1');
      final sandbox = YouVersionClientConfig.sandbox(appKey: 'key-2');
      final custom = YouVersionClientConfig(
        baseUri: Uri.parse('https://proxy.example.com/youversion///'),
        appKey: 'key-3',
      );

      expect(prod.baseUri.toString(), 'https://api.youversion.com');
      expect(sandbox.baseUri.toString(), 'https://api-dev.youversion.com');
      expect(custom.baseUri.toString(), 'https://proxy.example.com/youversion');
    });

    test(
      'resolves bearer token with override > provider > static order',
      () async {
        final config = YouVersionClientConfig.sandbox(
          appKey: 'k',
          bearerToken: 'static-tok',
          bearerTokenProvider: () async => 'provider-tok',
        );

        expect(await config.resolveBearerToken(), 'provider-tok');
        expect(
          await config.resolveBearerToken(override: 'override-tok'),
          'override-tok',
        );

        final staticOnly = config.copyWith(bearerToken: 'only-static');
        expect(await staticOnly.resolveBearerToken(), 'provider-tok');

        final fallback = YouVersionClientConfig.sandbox(
          appKey: 'k',
          bearerToken: 'static-only',
          bearerTokenProvider: () => '   ',
        );
        expect(await fallback.resolveBearerToken(), 'static-only');
      },
    );

    test('redacts secrets in config toString and exception URIs', () async {
      const appSecret = 'super-secret-app-key-999';
      const bearerSecret = 'super-secret-jwt-888';
      final config = YouVersionClientConfig.production(
        appKey: appSecret,
        appId: 'app-id-1',
        bearerToken: bearerSecret,
      );

      final renderedConfig = config.toString();
      expect(renderedConfig, isNot(contains(appSecret)));
      expect(renderedConfig, isNot(contains(bearerSecret)));
      expect(renderedConfig, contains('hasAppKey: true'));
      expect(renderedConfig, contains('hasBearerToken: true'));

      final sanitized = YouVersionApiException.sanitizeUri(
        Uri.parse(
          'https://api.youversion.com/v1/fonts/1/stylesheet'
          '?app_key=$appSecret&x-yvp-app-key=$appSecret&token=$bearerSecret&format=css',
        ),
      );
      expect(sanitized.queryParameters['app_key'], '<redacted>');
      expect(sanitized.queryParameters['x-yvp-app-key'], '<redacted>');
      expect(sanitized.queryParameters['token'], '<redacted>');
      expect(sanitized.queryParameters['format'], 'css');
      expect(sanitized.toString(), isNot(contains(appSecret)));
      expect(sanitized.toString(), isNot(contains(bearerSecret)));

      final transport = HttpYouVersionTransport(
        config: config,
        httpClient: MockClient((_) async => http.Response('Unauthorized', 401)),
      );
      await expectLater(
        () => transport.getJson(
          '/v1/test',
          queryParameters: <String, Object?>{'app_key': appSecret, 'ok': '1'},
        ),
        throwsA(
          isA<YouVersionApiException>()
              .having(
                (e) => e.uri?.queryParameters['app_key'],
                'redacted query',
                '<redacted>',
              )
              .having(
                (e) => e.uri.toString(),
                'uri string',
                isNot(contains(appSecret)),
              )
              .having(
                (e) => e.toString(),
                'toString',
                isNot(contains(appSecret)),
              ),
        ),
      );

      final clientErrTransport = HttpYouVersionTransport(
        config: config,
        httpClient: MockClient(
          (req) async => throw http.ClientException(
            'Socket error reaching ${req.url}',
            req.url,
          ),
        ),
      );
      await expectLater(
        () => clientErrTransport.getJson(
          '/v1/test',
          queryParameters: <String, Object?>{'token': bearerSecret},
        ),
        throwsA(
          isA<YouVersionApiException>()
              .having(
                (e) => e.message,
                'message',
                isNot(contains(bearerSecret)),
              )
              .having(
                (e) => e.uri.toString(),
                'uri string',
                isNot(contains(bearerSecret)),
              )
              .having(
                (e) => e.cause.toString(),
                'cause',
                isNot(contains(bearerSecret)),
              ),
        ),
      );
    });
  });

  group('HttpYouVersionTransport', () {
    test(
      'injects auth, bearer, accept-language, and default headers',
      () async {
        late http.Request captured;
        final mockClient = MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode(<String, Object?>{'ok': true}),
            200,
            headers: <String, String>{'content-type': 'application/json'},
          );
        });

        final transport = HttpYouVersionTransport(
          config: YouVersionClientConfig.sandbox(
            appKey: 'app-key-123',
            appId: 'app-id-456',
            bearerTokenProvider: () async => 'jwt-token',
            defaultAcceptLanguage: 'es',
            defaultHeaders: const <String, String>{'x-custom': 'val'},
          ),
          httpClient: mockClient,
        );

        final result = await transport.getJson(
          '/v1/bibles',
          queryParameters: <String, Object?>{
            'language_ranges[]': <String>['en', 'es'],
            'empty_list': const <String>[],
            'omitted': null,
          },
        );

        expect(result['ok'], isTrue);
        expect(captured.url.scheme, 'https');
        expect(captured.url.host, 'api-dev.youversion.com');
        expect(captured.url.path, '/v1/bibles');
        expect(captured.url.queryParametersAll['language_ranges[]'], <String>[
          'en',
          'es',
        ]);
        expect(captured.url.queryParameters.containsKey('empty_list'), isFalse);
        expect(captured.url.queryParameters.containsKey('omitted'), isFalse);
        expect(captured.headers['x-yvp-app-key'], 'app-key-123');
        expect(captured.headers['x-yvp-app-id'], 'app-id-456');
        expect(captured.headers['authorization'], 'Bearer jwt-token');
        expect(captured.headers['accept-language'], 'es');
        expect(captured.headers['x-custom'], 'val');
      },
    );

    test(
      'maps HTTP error codes, plain text errors, timeouts, network, and JSON errors to sealed leaves',
      () async {
        final cases =
            <int, ({YouVersionErrorKind kind, Matcher matcher, String tag})>{
              400: (
                kind: YouVersionErrorKind.badRequest,
                matcher: isA<YouVersionValidationException>(),
                tag: 'validation:400',
              ),
              401: (
                kind: YouVersionErrorKind.unauthorized,
                matcher: isA<YouVersionAuthException>().having(
                  (e) => e.isUnauthorized,
                  'isUnauthorized',
                  isTrue,
                ),
                tag: 'auth:401',
              ),
              403: (
                kind: YouVersionErrorKind.forbidden,
                matcher: isA<YouVersionAuthException>().having(
                  (e) => e.isForbidden,
                  'isForbidden',
                  isTrue,
                ),
                tag: 'auth:403',
              ),
              404: (
                kind: YouVersionErrorKind.notFound,
                matcher: isA<YouVersionNotFoundException>(),
                tag: 'not_found',
              ),
              422: (
                kind: YouVersionErrorKind.unprocessableEntity,
                matcher: isA<YouVersionValidationException>(),
                tag: 'validation:422',
              ),
              424: (
                kind: YouVersionErrorKind.failedDependency,
                matcher: isA<YouVersionClientException>(),
                tag: 'client:424',
              ),
              429: (
                kind: YouVersionErrorKind.rateLimited,
                matcher: isA<YouVersionRateLimitException>().having(
                  (e) => e.retryAfter,
                  'retryAfter',
                  const Duration(seconds: 5),
                ),
                tag: 'rate_limit:5',
              ),
              418: (
                kind: YouVersionErrorKind.clientError,
                matcher: isA<YouVersionClientException>(),
                tag: 'client:418',
              ),
              503: (
                kind: YouVersionErrorKind.serverError,
                matcher: isA<YouVersionServerException>(),
                tag: 'server:503',
              ),
            };

        for (final entry in cases.entries) {
          final transport = HttpYouVersionTransport(
            config: YouVersionClientConfig.production(appKey: 'k'),
            httpClient: MockClient(
              (_) async => http.Response(
                jsonEncode(<String, Object?>{
                  'code': 'err_${entry.key}',
                  'message': 'Failure ${entry.key}',
                }),
                entry.key,
                headers: entry.key == 429
                    ? const <String, String>{'Retry-After': '5'}
                    : const <String, String>{},
              ),
            ),
          );
          await expectLater(
            () => transport.getJson('/v1/bibles'),
            throwsA(
              allOf(
                entry.value.matcher,
                isA<YouVersionApiException>()
                    .having((e) => e.statusCode, 'statusCode', entry.key)
                    .having((e) => e.code, 'code', 'err_${entry.key}')
                    .having((e) => e.message, 'message', 'Failure ${entry.key}')
                    .having((e) => e.kind, 'kind', entry.value.kind)
                    .having(
                      _tagForException,
                      'exhaustive switch tag',
                      entry.value.tag,
                    ),
              ),
            ),
          );
        }

        // Plain text error body
        final plainTransport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'k'),
          httpClient: MockClient(
            (_) async => http.Response('Gateway Bad', 502),
          ),
        );
        await expectLater(
          () => plainTransport.getJson('/v1/bibles'),
          throwsA(
            isA<YouVersionServerException>()
                .having((e) => e.isRetryable, 'isRetryable', isTrue)
                .having((e) => e.message, 'message', 'Gateway Bad'),
          ),
        );

        // Apigee fault envelope body
        final apigeeTransport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'bad-key'),
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode(<String, Object?>{
                'fault': <String, Object?>{
                  'faultstring': 'Invalid ApiKey',
                  'detail': <String, Object?>{
                    'errorcode': 'oauth.v2.InvalidApiKey',
                  },
                },
              }),
              401,
            ),
          ),
        );
        await expectLater(
          () => apigeeTransport.getJson('/v1/verse-of-the-days/1'),
          throwsA(
            isA<YouVersionAuthException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
                .having((e) => e.isAuthError, 'isAuthError', isTrue)
                .having((e) => e.code, 'code', 'oauth.v2.InvalidApiKey')
                .having((e) => e.message, 'message', 'Invalid ApiKey'),
          ),
        );

        // Invalid JSON on 200
        final badJsonTransport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'k'),
          httpClient: MockClient((_) async => http.Response('{bad', 200)),
        );
        await expectLater(
          () => badJsonTransport.getJson('/v1/bibles'),
          throwsA(
            isA<YouVersionDecodingException>()
                .having((e) => e.kind, 'kind', YouVersionErrorKind.decoding)
                .having(_tagForException, 'tag', 'decoding'),
          ),
        );

        // Network ClientException
        final networkTransport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(appKey: 'k'),
          httpClient: MockClient(
            (_) async => throw http.ClientException('socket closed'),
          ),
        );
        await expectLater(
          () => networkTransport.getJson('/v1/bibles'),
          throwsA(
            isA<YouVersionNetworkException>()
                .having((e) => e.kind, 'kind', YouVersionErrorKind.network)
                .having((e) => e.isRetryable, 'isRetryable', isTrue)
                .having(_tagForException, 'tag', 'network'),
          ),
        );

        // Timeout
        final timeoutTransport = HttpYouVersionTransport(
          config: YouVersionClientConfig.production(
            appKey: 'k',
            requestTimeout: const Duration(milliseconds: 10),
          ),
          httpClient: MockClient((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 80));
            return http.Response('{}', 200);
          }),
        );
        await expectLater(
          () => timeoutTransport.getJson('/v1/bibles'),
          throwsA(
            isA<YouVersionTimeoutException>()
                .having((e) => e.kind, 'kind', YouVersionErrorKind.timeout)
                .having(
                  (e) => e.timeout,
                  'timeout',
                  const Duration(milliseconds: 10),
                )
                .having(_tagForException, 'tag', 'timeout:10'),
          ),
        );
      },
    );
  });

  group('YouVersionPageSize and YouVersionPaginator', () {
    test('validates page size bounds and emits wire values', () {
      expect(YouVersionPageSize.count(1).wireValue, '1');
      expect(YouVersionPageSize.count(99).wireValue, '99');
      expect(const YouVersionPageSize.all().wireValue, '*');
      expect(() => YouVersionPageSize.count(0), throwsRangeError);
      expect(() => YouVersionPageSize.count(100), throwsRangeError);
    });

    test(
      'collects multi-page items and guards against duplicate next tokens',
      () async {
        final pages = <String?, YouVersionPage<int>>{
          null: YouVersionPage<int>(
            data: const <int>[1, 2],
            nextPageToken: 'p2',
          ),
          'p2': YouVersionPage<int>(data: const <int>[3], nextPageToken: 'p3'),
          'p3': YouVersionPage<int>(data: const <int>[4], nextPageToken: null),
        };
        final items = await YouVersionPaginator.collectAll<int>(
          (token) async => pages[token]!,
        );
        expect(items, const <int>[1, 2, 3, 4]);

        var calls = 0;
        final cyclic = await YouVersionPaginator.collectAll<int>((token) async {
          calls++;
          return YouVersionPage<int>(
            data: <int>[calls],
            nextPageToken: 'same-token',
          );
        });
        expect(cyclic, const <int>[1, 2]);
      },
    );
  });

  group('YouVersionServiceRegistry and Boundary', () {
    test('validates contract semver compatibility and duplicate IDs', () {
      final svc = _StubService(
        YouVersionServiceDescriptor(
          id: 'youversion.service.stub',
          resourceGroup: 'stub',
          version: '1.0.0',
          contractReq: '^1.0.0',
          authRequirement: YouVersionAuthRequirement.appKeyOnly,
          endpoints: const <String>['GET /v1/stub'],
        ),
      );
      final registry = YouVersionServiceRegistry(<YouVersionNanoService>[svc]);
      expect(registry.get<_StubService>(), same(svc));
      expect(registry.byId('youversion.service.stub'), same(svc));

      expect(
        () => YouVersionServiceRegistry(<YouVersionNanoService>[svc, svc]),
        throwsStateError,
      );

      final incompatible = _StubService(
        YouVersionServiceDescriptor(
          id: 'youversion.service.bad',
          resourceGroup: 'bad',
          version: '2.0.0',
          contractReq: '^2.0.0',
          authRequirement: YouVersionAuthRequirement.appKeyOnly,
          endpoints: const <String>['GET /v1/bad'],
        ),
      );
      expect(
        () => YouVersionServiceRegistry(<YouVersionNanoService>[incompatible]),
        throwsStateError,
      );
    });

    test(
      'boundary traps exceptions into YouVersionFailure and emits diagnostics',
      () async {
        final diagnostics = <YouVersionServiceDiagnostic>[];
        final boundary = YouVersionServiceBoundary(
          onDiagnostic: diagnostics.add,
        );

        final ok = await boundary.run<int>(
          serviceId: 'youversion.service.bibles',
          operation: 'getBible',
          action: () async => 3034,
        );
        expect(ok, isA<YouVersionSuccess<int>>());
        expect((ok as YouVersionSuccess<int>).value, 3034);

        final fail = await boundary.run<int>(
          serviceId: 'youversion.service.bibles',
          operation: 'getBible',
          action: () async => throw const FormatException('bad payload'),
        );
        expect(fail, isA<YouVersionFailure<int>>());
        final decodingErr = (fail as YouVersionFailure<int>).exception;
        expect(decodingErr, isA<YouVersionDecodingException>());
        expect(decodingErr.kind, YouVersionErrorKind.decoding);

        final unknownFail = await boundary.run<int>(
          serviceId: 'youversion.service.bibles',
          operation: 'getBible',
          action: () async => throw StateError('unexpected bug'),
        );
        expect(unknownFail, isA<YouVersionFailure<int>>());
        final unknownErr = (unknownFail as YouVersionFailure<int>).exception;
        expect(unknownErr, isA<YouVersionUnknownException>());
        expect(_tagForException(unknownErr), 'unknown');

        expect(diagnostics, hasLength(2));
        expect(diagnostics.first.serviceId, 'youversion.service.bibles');
      },
    );
  });
}

String _tagForException(YouVersionApiException err) => switch (err) {
  YouVersionAuthException(:final statusCode) => 'auth:$statusCode',
  YouVersionNotFoundException() => 'not_found',
  YouVersionRateLimitException(:final retryAfter) =>
    'rate_limit:${retryAfter?.inSeconds}',
  YouVersionValidationException(:final statusCode) => 'validation:$statusCode',
  YouVersionClientException(:final statusCode) => 'client:$statusCode',
  YouVersionServerException(:final statusCode) => 'server:$statusCode',
  YouVersionNetworkException() => 'network',
  YouVersionTimeoutException(:final timeout) =>
    'timeout:${timeout?.inMilliseconds}',
  YouVersionDecodingException() => 'decoding',
  YouVersionUnknownException() => 'unknown',
};

final class _StubService implements YouVersionNanoService {
  const _StubService(this.descriptor);

  @override
  final YouVersionServiceDescriptor descriptor;
}
